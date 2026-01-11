;; CoverStack - Decentralized Insurance Protocol
;; A Bitcoin-backed insurance platform on Stacks

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-insufficient-balance (err u103))
(define-constant err-policy-expired (err u104))
(define-constant err-policy-active (err u105))
(define-constant err-claim-too-early (err u106))
(define-constant err-unauthorized (err u107))
(define-constant err-invalid-amount (err u108))

;; Data Variables
(define-data-var policy-counter uint u0)
(define-data-var claim-counter uint u0)
(define-data-var total-pool-balance uint u0)
(define-data-var protocol-fee-percentage uint u250) ;; 2.5% (basis points)

;; Policy Types
(define-constant policy-type-wallet u1)
(define-constant policy-type-smart-contract u2)
(define-constant policy-type-transaction u3)

;; Claim Status
(define-constant claim-pending u0)
(define-constant claim-approved u1)
(define-constant claim-rejected u2)
(define-constant claim-paid u3)

;; Data Maps
(define-map policies
  { policy-id: uint }
  {
    owner: principal,
    policy-type: uint,
    coverage-amount: uint,
    premium-paid: uint,
    start-block: uint,
    end-block: uint,
    active: bool,
    claimed: bool
  }
)

(define-map claims
  { claim-id: uint }
  {
    policy-id: uint,
    claimant: principal,
    claim-amount: uint,
    claim-block: uint,
    status: uint,
    evidence-hash: (string-ascii 64)
  }
)

(define-map user-policies
  { user: principal }
  { policy-ids: (list 100 uint) }
)

(define-map pool-contributions
  { contributor: principal }
  { amount: uint }
)

;; Read-Only Functions
(define-read-only (get-policy (policy-id uint))
  (map-get? policies { policy-id: policy-id })
)

(define-read-only (get-claim (claim-id uint))
  (map-get? claims { claim-id: claim-id })
)

(define-read-only (get-user-policies (user principal))
  (default-to 
    { policy-ids: (list) }
    (map-get? user-policies { user: user })
  )
)

(define-read-only (get-pool-balance)
  (var-get total-pool-balance)
)

(define-read-only (get-user-contribution (user principal))
  (default-to 
    { amount: u0 }
    (map-get? pool-contributions { contributor: user })
  )
)

(define-read-only (calculate-premium (coverage-amount uint) (duration-blocks uint))
  ;; Simple premium calculation: 1% of coverage + 0.01 STX per block
  (let
    (
      (base-premium (/ coverage-amount u100))
      (duration-premium (/ (* duration-blocks u1000000) u100))
    )
    (+ base-premium duration-premium)
  )
)

;; Public Functions

;; Purchase Insurance Policy
(define-public (purchase-policy (policy-type uint) (coverage-amount uint) (duration-blocks uint))
  (let
    (
      (policy-id (+ (var-get policy-counter) u1))
      (premium (calculate-premium coverage-amount duration-blocks))
      (user-policy-list (get policy-ids (get-user-policies tx-sender)))
    )
    (asserts! (> coverage-amount u0) err-invalid-amount)
    (asserts! (> duration-blocks u0) err-invalid-amount)
    
    ;; Transfer premium to contract
    (try! (stx-transfer? premium tx-sender (as-contract tx-sender)))
    
    ;; Update pool balance
    (var-set total-pool-balance (+ (var-get total-pool-balance) premium))
    
    ;; Create policy
    (map-set policies
      { policy-id: policy-id }
      {
        owner: tx-sender,
        policy-type: policy-type,
        coverage-amount: coverage-amount,
        premium-paid: premium,
        start-block: block-height,
        end-block: (+ block-height duration-blocks),
        active: true,
        claimed: false
      }
    )
    
    ;; Update user policies list
    (map-set user-policies
      { user: tx-sender }
      { policy-ids: (unwrap-panic (as-max-len? (append user-policy-list policy-id) u100)) }
    )
    
    ;; Increment counter
    (var-set policy-counter policy-id)
    
    (ok policy-id)
  )
)

;; Submit Claim
(define-public (submit-claim (policy-id uint) (claim-amount uint) (evidence-hash (string-ascii 64)))
  (let
    (
      (policy (unwrap! (get-policy policy-id) err-not-found))
      (claim-id (+ (var-get claim-counter) u1))
    )
    ;; Verify policy ownership
    (asserts! (is-eq (get owner policy) tx-sender) err-unauthorized)
    
    ;; Verify policy is active
    (asserts! (get active policy) err-policy-expired)
    
    ;; Verify policy hasn't been claimed
    (asserts! (not (get claimed policy)) err-already-exists)
    
    ;; Verify within policy period
    (asserts! (<= block-height (get end-block policy)) err-policy-expired)
    
    ;; Verify claim amount doesn't exceed coverage
    (asserts! (<= claim-amount (get coverage-amount policy)) err-invalid-amount)
    
    ;; Create claim
    (map-set claims
      { claim-id: claim-id }
      {
        policy-id: policy-id,
        claimant: tx-sender,
        claim-amount: claim-amount,
        claim-block: block-height,
        status: claim-pending,
        evidence-hash: evidence-hash
      }
    )
    
    ;; Increment counter
    (var-set claim-counter claim-id)
    
    (ok claim-id)
  )
)

;; Approve Claim (Owner only - in production this would be a DAO vote)
(define-public (approve-claim (claim-id uint))
  (let
    (
      (claim (unwrap! (get-claim claim-id) err-not-found))
      (policy (unwrap! (get-policy (get policy-id claim)) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-eq (get status claim) claim-pending) err-not-found)
    
    ;; Update claim status
    (map-set claims
      { claim-id: claim-id }
      (merge claim { status: claim-approved })
    )
    
    (ok true)
  )
)

;; Process Claim Payment
(define-public (pay-claim (claim-id uint))
  (let
    (
      (claim (unwrap! (get-claim claim-id) err-not-found))
      (policy (unwrap! (get-policy (get policy-id claim)) err-not-found))
      (claim-amount (get claim-amount claim))
    )
    ;; Verify claim is approved
    (asserts! (is-eq (get status claim) claim-approved) err-unauthorized)
    
    ;; Verify sufficient pool balance
    (asserts! (>= (var-get total-pool-balance) claim-amount) err-insufficient-balance)
    
    ;; Transfer claim amount to claimant
    (try! (as-contract (stx-transfer? claim-amount tx-sender (get claimant claim))))
    
    ;; Update pool balance
    (var-set total-pool-balance (- (var-get total-pool-balance) claim-amount))
    
    ;; Update claim status
    (map-set claims
      { claim-id: claim-id }
      (merge claim { status: claim-paid })
    )
    
    ;; Mark policy as claimed
    (map-set policies
      { policy-id: (get policy-id claim) }
      (merge policy { claimed: true, active: false })
    )
    
    (ok true)
  )
)

;; Contribute to Insurance Pool
(define-public (contribute-to-pool (amount uint))
  (let
    (
      (current-contribution (get amount (get-user-contribution tx-sender)))
    )
    (asserts! (> amount u0) err-invalid-amount)
    
    ;; Transfer contribution to contract
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    ;; Update pool balance
    (var-set total-pool-balance (+ (var-get total-pool-balance) amount))
    
    ;; Track user contribution
    (map-set pool-contributions
      { contributor: tx-sender }
      { amount: (+ current-contribution amount) }
    )
    
    (ok true)
  )
)

;; Cancel Policy (only if not claimed and before expiry)
(define-public (cancel-policy (policy-id uint))
  (let
    (
      (policy (unwrap! (get-policy policy-id) err-not-found))
      (refund-amount (/ (get premium-paid policy) u2)) ;; 50% refund
    )
    (asserts! (is-eq (get owner policy) tx-sender) err-unauthorized)
    (asserts! (get active policy) err-policy-expired)
    (asserts! (not (get claimed policy)) err-already-exists)
    
    ;; Deactivate policy
    (map-set policies
      { policy-id: policy-id }
      (merge policy { active: false })
    )
    
    ;; Process refund
    (try! (as-contract (stx-transfer? refund-amount tx-sender (get owner policy))))
    
    ;; Update pool balance
    (var-set total-pool-balance (- (var-get total-pool-balance) refund-amount))
    
    (ok true)
  )
)