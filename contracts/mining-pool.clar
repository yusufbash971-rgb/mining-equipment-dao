;; Mining Equipment Co-Ownership DAO
;; A decentralized system for pooling funds to purchase mining equipment and distribute profits

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-member (err u101))
(define-constant err-insufficient-balance (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-proposal-not-found (err u104))
(define-constant err-proposal-expired (err u105))
(define-constant err-already-voted (err u106))
(define-constant err-proposal-not-approved (err u107))
(define-constant err-insufficient-funds (err u108))
(define-constant err-transfer-failed (err u109))
(define-constant err-paused (err u110))
(define-constant err-invalid-proposal (err u111))
(define-constant err-no-earnings (err u112))

;; Minimum deposit amount (1000 microSTX)
(define-constant min-deposit u1000000)

;; Proposal voting period in blocks
(define-constant voting-period u1440)

;; Approval threshold percentage (60%)
(define-constant approval-threshold u60)

;; Data Variables
(define-data-var total-capital uint u0)
(define-data-var total-members uint u0)
(define-data-var total-mining-revenue uint u0)
(define-data-var total-distributed uint u0)
(define-data-var proposal-nonce uint u0)
(define-data-var contract-paused bool false)
(define-data-var total-equipment-purchased uint u0)
(define-data-var maintenance-fund uint u0)

;; Data Maps
(define-map members
  principal
  {
    capital-contributed: uint,
    earnings-withdrawn: uint,
    join-block: uint,
    vote-count: uint,
    is-active: bool
  }
)

(define-map member-earnings
  principal
  uint
)

(define-map proposals
  uint
  {
    proposer: principal,
    equipment-name: (string-ascii 100),
    cost: uint,
    description: (string-ascii 500),
    created-at: uint,
    expires-at: uint,
    votes-for: uint,
    votes-against: uint,
    total-voters: uint,
    executed: bool,
    approved: bool
  }
)

(define-map proposal-votes
  { proposal-id: uint, voter: principal }
  { vote: bool, weight: uint }
)

(define-map equipment-registry
  uint
  {
    name: (string-ascii 100),
    purchase-cost: uint,
    purchase-block: uint,
    total-revenue-generated: uint,
    operational: bool
  }
)

;; Private Functions

(define-private (calculate-ownership-percentage (member principal))
  (let
    (
      (member-data (unwrap! (map-get? members member) u0))
      (member-capital (get capital-contributed member-data))
      (total (var-get total-capital))
    )
    (if (is-eq total u0)
      u0
      ;; Calculate percentage with 2 decimal precision (multiply by 10000)
      (/ (* member-capital u10000) total)
    )
  )
)

(define-private (calculate-member-share (member principal) (revenue uint))
  (let
    (
      (ownership-pct (calculate-ownership-percentage member))
    )
    (/ (* revenue ownership-pct) u10000)
  )
)

(define-private (is-member (account principal))
  (match (map-get? members account)
    member-data (get is-active member-data)
    false
  )
)

(define-private (update-member-earnings (member principal) (amount uint))
  (let
    (
      (current-earnings (default-to u0 (map-get? member-earnings member)))
    )
    (map-set member-earnings member (+ current-earnings amount))
  )
)

;; Public Functions

(define-public (deposit-capital (amount uint))
  (begin
    (asserts! (not (var-get contract-paused)) err-paused)
    (asserts! (>= amount min-deposit) err-invalid-amount)
    
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    (match (map-get? members tx-sender)
      member-data
      (begin
        (map-set members tx-sender
          (merge member-data {
            capital-contributed: (+ (get capital-contributed member-data) amount)
          })
        )
        (var-set total-capital (+ (var-get total-capital) amount))
        (ok true)
      )
      (begin
        (map-set members tx-sender {
          capital-contributed: amount,
          earnings-withdrawn: u0,
          join-block: stacks-block-height,
          vote-count: u0,
          is-active: true
        })
        (var-set total-capital (+ (var-get total-capital) amount))
        (var-set total-members (+ (var-get total-members) u1))
        (ok true)
      )
    )
  )
)

(define-public (withdraw-earnings)
  (let
    (
      (earnings (default-to u0 (map-get? member-earnings tx-sender)))
      (member-data (unwrap! (map-get? members tx-sender) err-not-member))
      (recipient tx-sender)
    )
    (asserts! (not (var-get contract-paused)) err-paused)
    (asserts! (get is-active member-data) err-not-member)
    (asserts! (> earnings u0) err-no-earnings)
    
    (try! (as-contract (stx-transfer? earnings tx-sender recipient)))
    
    (map-set members recipient
      (merge member-data {
        earnings-withdrawn: (+ (get earnings-withdrawn member-data) earnings)
      })
    )
    (map-set member-earnings recipient u0)
    (var-set total-distributed (+ (var-get total-distributed) earnings))
    
    (ok earnings)
  )
)

(define-public (propose-equipment-purchase (equipment-name (string-ascii 100)) (cost uint) (description (string-ascii 500)))
  (let
    (
      (proposal-id (var-get proposal-nonce))
    )
    (asserts! (not (var-get contract-paused)) err-paused)
    (asserts! (is-member tx-sender) err-not-member)
    (asserts! (> cost u0) err-invalid-amount)
    (asserts! (<= cost (stx-get-balance (as-contract tx-sender))) err-insufficient-funds)
    
    (map-set proposals proposal-id {
      proposer: tx-sender,
      equipment-name: equipment-name,
      cost: cost,
      description: description,
      created-at: stacks-block-height,
      expires-at: (+ stacks-block-height voting-period),
      votes-for: u0,
      votes-against: u0,
      total-voters: u0,
      executed: false,
      approved: false
    })
    
    (var-set proposal-nonce (+ proposal-id u1))
    (ok proposal-id)
  )
)

(define-public (vote-on-proposal (proposal-id uint) (vote-for bool))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
      (member-data (unwrap! (map-get? members tx-sender) err-not-member))
      (vote-weight (calculate-ownership-percentage tx-sender))
    )
    (asserts! (not (var-get contract-paused)) err-paused)
    (asserts! (get is-active member-data) err-not-member)
    (asserts! (<= stacks-block-height (get expires-at proposal)) err-proposal-expired)
    (asserts! (is-none (map-get? proposal-votes { proposal-id: proposal-id, voter: tx-sender })) err-already-voted)
    
    (map-set proposal-votes
      { proposal-id: proposal-id, voter: tx-sender }
      { vote: vote-for, weight: vote-weight }
    )
    
    (map-set proposals proposal-id
      (merge proposal {
        votes-for: (if vote-for (+ (get votes-for proposal) vote-weight) (get votes-for proposal)),
        votes-against: (if vote-for (get votes-against proposal) (+ (get votes-against proposal) vote-weight)),
        total-voters: (+ (get total-voters proposal) u1)
      })
    )
    
    (map-set members tx-sender
      (merge member-data {
        vote-count: (+ (get vote-count member-data) u1)
      })
    )
    
    (ok true)
  )
)

(define-public (execute-purchase (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
      (votes-for (get votes-for proposal))
      (votes-against (get votes-against proposal))
      (total-votes (+ votes-for votes-against))
      (equipment-id (var-get total-equipment-purchased))
    )
    (asserts! (not (var-get contract-paused)) err-paused)
    (asserts! (> stacks-block-height (get expires-at proposal)) err-proposal-expired)
    (asserts! (not (get executed proposal)) err-invalid-proposal)
    
    (if (and (> total-votes u0) (>= (/ (* votes-for u100) total-votes) approval-threshold))
      (begin
        (map-set proposals proposal-id
          (merge proposal {
            executed: true,
            approved: true
          })
        )
        
        (map-set equipment-registry equipment-id {
          name: (get equipment-name proposal),
          purchase-cost: (get cost proposal),
          purchase-block: stacks-block-height,
          total-revenue-generated: u0,
          operational: true
        })
        
        (var-set total-equipment-purchased (+ equipment-id u1))
        (ok true)
      )
      (begin
        (map-set proposals proposal-id
          (merge proposal {
            executed: true,
            approved: false
          })
        )
        (ok false)
      )
    )
  )
)

(define-public (deposit-mining-revenue (amount uint))
  (begin
    (asserts! (not (var-get contract-paused)) err-paused)
    (asserts! (> amount u0) err-invalid-amount)
    
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    (var-set total-mining-revenue (+ (var-get total-mining-revenue) amount))
    
    (ok true)
  )
)

(define-public (distribute-revenue-to-member (member principal))
  (let
    (
      (member-data (unwrap! (map-get? members member) err-not-member))
      (total-revenue (var-get total-mining-revenue))
      (member-share (calculate-member-share member total-revenue))
    )
    (asserts! (not (var-get contract-paused)) err-paused)
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (get is-active member-data) err-not-member)
    
    (update-member-earnings member member-share)
    (ok member-share)
  )
)

(define-public (allocate-maintenance-fund (amount uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (<= amount (stx-get-balance (as-contract tx-sender))) err-insufficient-funds)
    
    (var-set maintenance-fund (+ (var-get maintenance-fund) amount))
    (ok true)
  )
)

(define-public (toggle-pause)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-paused (not (var-get contract-paused)))
    (ok (var-get contract-paused))
  )
)

(define-public (deactivate-member (member principal))
  (let
    (
      (member-data (unwrap! (map-get? members member) err-not-member))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set members member
      (merge member-data {
        is-active: false
      })
    )
    (ok true)
  )
)

;; Read-only Functions

(define-read-only (get-member-info (member principal))
  (map-get? members member)
)

(define-read-only (get-member-earnings (member principal))
  (default-to u0 (map-get? member-earnings member))
)

(define-read-only (get-ownership-percentage (member principal))
  (ok (calculate-ownership-percentage member))
)

(define-read-only (get-claimable-amount (member principal))
  (ok (default-to u0 (map-get? member-earnings member)))
)

(define-read-only (get-dao-stats)
  (ok {
    total-capital: (var-get total-capital),
    total-members: (var-get total-members),
    total-mining-revenue: (var-get total-mining-revenue),
    total-distributed: (var-get total-distributed),
    total-equipment: (var-get total-equipment-purchased),
    maintenance-fund: (var-get maintenance-fund),
    paused: (var-get contract-paused)
  })
)

(define-read-only (get-proposal-details (proposal-id uint))
  (map-get? proposals proposal-id)
)

(define-read-only (get-proposal-vote (proposal-id uint) (voter principal))
  (map-get? proposal-votes { proposal-id: proposal-id, voter: voter })
)

(define-read-only (get-equipment-info (equipment-id uint))
  (map-get? equipment-registry equipment-id)
)

(define-read-only (get-total-treasury)
  (ok (stx-get-balance (as-contract tx-sender)))
)

(define-read-only (get-contract-status)
  (ok {
    is-paused: (var-get contract-paused),
    total-proposals: (var-get proposal-nonce),
    treasury-balance: (stx-get-balance (as-contract tx-sender))
  })
)

(define-read-only (calculate-potential-share (member principal) (revenue uint))
  (ok (calculate-member-share member revenue))
)

(define-read-only (is-proposal-approved (proposal-id uint))
  (match (map-get? proposals proposal-id)
    proposal
    (let
      (
        (votes-for (get votes-for proposal))
        (votes-against (get votes-against proposal))
        (total-votes (+ votes-for votes-against))
      )
      (ok (and 
        (> total-votes u0)
        (>= (/ (* votes-for u100) total-votes) approval-threshold)
      ))
    )
    (ok false)
  )
)

(define-read-only (get-member-voting-power (member principal))
  (ok (calculate-ownership-percentage member))
)

;; title: mining-pool
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

