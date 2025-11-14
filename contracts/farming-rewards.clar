;; Tokenized Smart Farming Rewards Program
;; A blockchain-based system that rewards farmers for verified sustainable practices

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-practice (err u104))
(define-constant err-already-claimed (err u105))
(define-constant err-not-verified (err u106))
(define-constant err-invalid-params (err u107))
(define-constant err-not-verifier (err u108))
(define-constant err-insufficient-balance (err u109))

;; Practice type constants
(define-constant practice-water-conservation u1)
(define-constant practice-organic-farming u2)
(define-constant practice-soil-health u3)
(define-constant practice-carbon-reduction u4)
(define-constant practice-biodiversity u5)

;; Verification status constants
(define-constant status-pending u0)
(define-constant status-approved u1)
(define-constant status-rejected u2)

;; Token rate constants (base amounts in micro-tokens)
(define-constant base-token-amount u1000000)
(define-constant high-impact-multiplier u3)
(define-constant medium-impact-multiplier u2)
(define-constant standard-multiplier u1)

;; Data Variables
(define-data-var total-farmers uint u0)
(define-data-var total-practices-submitted uint u0)
(define-data-var total-tokens-distributed uint u0)
(define-data-var contract-initialized bool false)
(define-data-var seasonal-bonus-active bool false)
(define-data-var seasonal-bonus-multiplier uint u150) ;; 150% = 1.5x

;; Data Maps

;; Farmer registry
(define-map farmers
  principal
  {
    farmer-id: uint,
    location: (string-ascii 100),
    farm-size: uint,
    registration-date: uint,
    total-practices: uint,
    sustainability-score: uint,
    active: bool
  }
)

;; Farmer token balances
(define-map farmer-balances
  principal
  { 
    available: uint,
    claimed: uint,
    pending: uint
  }
)

;; Practice submissions
(define-map practices
  uint
  {
    practice-id: uint,
    farmer: principal,
    practice-type: uint,
    description: (string-ascii 256),
    evidence-hash: (string-ascii 64),
    submission-date: uint,
    verification-status: uint,
    verified-by: (optional principal),
    verification-date: (optional uint),
    impact-level: uint,
    tokens-awarded: uint,
    claimed: bool
  }
)

;; Verifier authorization
(define-map verifiers
  principal
  {
    authorized: bool,
    verifications-count: uint,
    added-date: uint
  }
)

;; Practice counts by type for analytics
(define-map practice-type-counts
  uint
  uint
)

;; Farmer practice lookup (farmer -> list of practice IDs)
(define-map farmer-practice-ids
  { farmer: principal, index: uint }
  uint
)

;; Private Functions

(define-private (is-contract-owner)
  (is-eq tx-sender contract-owner)
)

(define-private (is-authorized-verifier (verifier principal))
  (match (map-get? verifiers verifier)
    verifier-data (get authorized verifier-data)
    false
  )
)

(define-private (calculate-token-reward (practice-type uint) (impact-level uint))
  (let
    (
      (base-multiplier (if (is-eq impact-level u3)
        high-impact-multiplier
        (if (is-eq impact-level u2)
          medium-impact-multiplier
          standard-multiplier
        )
      ))
      (base-reward (* base-token-amount base-multiplier))
      (seasonal-adjustment (if (var-get seasonal-bonus-active)
        (/ (* base-reward (var-get seasonal-bonus-multiplier)) u100)
        base-reward
      ))
    )
    seasonal-adjustment
  )
)

(define-private (increment-practice-type-count (practice-type uint))
  (let
    (
      (current-count (default-to u0 (map-get? practice-type-counts practice-type)))
    )
    (map-set practice-type-counts practice-type (+ current-count u1))
  )
)

(define-private (update-farmer-sustainability-score (farmer principal) (practice-type uint) (impact-level uint))
  (match (map-get? farmers farmer)
    farmer-data
      (let
        (
          (score-increase (* practice-type impact-level))
          (new-score (+ (get sustainability-score farmer-data) score-increase))
        )
        (map-set farmers farmer (merge farmer-data { sustainability-score: new-score }))
        true
      )
    false
  )
)

;; Public Functions

;; Initialize contract
(define-public (initialize)
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (asserts! (not (var-get contract-initialized)) err-already-exists)
    (var-set contract-initialized true)
    (ok true)
  )
)

;; Register a new farmer
(define-public (register-farmer (location (string-ascii 100)) (farm-size uint))
  (let
    (
      (farmer-id (+ (var-get total-farmers) u1))
    )
    (asserts! (> farm-size u0) err-invalid-params)
    (asserts! (is-none (map-get? farmers tx-sender)) err-already-exists)
    (map-set farmers tx-sender {
      farmer-id: farmer-id,
      location: location,
      farm-size: farm-size,
      registration-date: stacks-block-height,
      total-practices: u0,
      sustainability-score: u0,
      active: true
    })
    (map-set farmer-balances tx-sender {
      available: u0,
      claimed: u0,
      pending: u0
    })
    (var-set total-farmers farmer-id)
    (ok farmer-id)
  )
)

;; Submit a sustainable practice
(define-public (submit-practice 
  (practice-type uint) 
  (description (string-ascii 256)) 
  (evidence-hash (string-ascii 64))
  (impact-level uint)
)
  (let
    (
      (practice-id (+ (var-get total-practices-submitted) u1))
      (farmer-data (unwrap! (map-get? farmers tx-sender) err-not-found))
      (farmer-practice-count (get total-practices farmer-data))
    )
    (asserts! (get active farmer-data) err-unauthorized)
    (asserts! (and (>= practice-type u1) (<= practice-type u5)) err-invalid-practice)
    (asserts! (and (>= impact-level u1) (<= impact-level u3)) err-invalid-params)
    (map-set practices practice-id {
      practice-id: practice-id,
      farmer: tx-sender,
      practice-type: practice-type,
      description: description,
      evidence-hash: evidence-hash,
      submission-date: stacks-block-height,
      verification-status: status-pending,
      verified-by: none,
      verification-date: none,
      impact-level: impact-level,
      tokens-awarded: u0,
      claimed: false
    })
    (map-set farmer-practice-ids 
      { farmer: tx-sender, index: farmer-practice-count }
      practice-id
    )
    (map-set farmers tx-sender (merge farmer-data { 
      total-practices: (+ farmer-practice-count u1) 
    }))
    (var-set total-practices-submitted practice-id)
    (increment-practice-type-count practice-type)
    (ok practice-id)
  )
)

;; Verify a practice (verifier only)
(define-public (verify-practice (practice-id uint) (approved bool))
  (let
    (
      (practice-data (unwrap! (map-get? practices practice-id) err-not-found))
      (new-status (if approved status-approved status-rejected))
      (tokens (if approved 
        (calculate-token-reward 
          (get practice-type practice-data) 
          (get impact-level practice-data)
        )
        u0
      ))
      (farmer (get farmer practice-data))
      (farmer-balance (unwrap! (map-get? farmer-balances farmer) err-not-found))
    )
    (asserts! (is-authorized-verifier tx-sender) err-not-verifier)
    (asserts! (is-eq (get verification-status practice-data) status-pending) err-invalid-practice)
    (map-set practices practice-id (merge practice-data {
      verification-status: new-status,
      verified-by: (some tx-sender),
      verification-date: (some stacks-block-height),
      tokens-awarded: tokens
    }))
    (if approved
      (begin
        (map-set farmer-balances farmer (merge farmer-balance {
          available: (+ (get available farmer-balance) tokens),
          pending: (if (>= (get pending farmer-balance) tokens)
            (- (get pending farmer-balance) tokens)
            u0
          )
        }))
        (update-farmer-sustainability-score 
          farmer 
          (get practice-type practice-data) 
          (get impact-level practice-data)
        )
        (ok tokens)
      )
      (ok u0)
    )
  )
)

;; Claim rewards
(define-public (claim-rewards (practice-id uint))
  (let
    (
      (practice-data (unwrap! (map-get? practices practice-id) err-not-found))
      (farmer-balance (unwrap! (map-get? farmer-balances tx-sender) err-not-found))
      (tokens (get tokens-awarded practice-data))
    )
    (asserts! (is-eq (get farmer practice-data) tx-sender) err-unauthorized)
    (asserts! (is-eq (get verification-status practice-data) status-approved) err-not-verified)
    (asserts! (not (get claimed practice-data)) err-already-claimed)
    (asserts! (>= (get available farmer-balance) tokens) err-insufficient-balance)
    (map-set practices practice-id (merge practice-data { claimed: true }))
    (map-set farmer-balances tx-sender (merge farmer-balance {
      available: (- (get available farmer-balance) tokens),
      claimed: (+ (get claimed farmer-balance) tokens)
    }))
    (var-set total-tokens-distributed (+ (var-get total-tokens-distributed) tokens))
    (ok tokens)
  )
)

;; Register a verifier (owner only)
(define-public (register-verifier (verifier principal))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (asserts! (is-none (map-get? verifiers verifier)) err-already-exists)
    (map-set verifiers verifier {
      authorized: true,
      verifications-count: u0,
      added-date: stacks-block-height
    })
    (ok true)
  )
)

;; Remove a verifier (owner only)
(define-public (remove-verifier (verifier principal))
  (let
    (
      (verifier-data (unwrap! (map-get? verifiers verifier) err-not-found))
    )
    (asserts! (is-contract-owner) err-owner-only)
    (map-set verifiers verifier (merge verifier-data { authorized: false }))
    (ok true)
  )
)

;; Update seasonal bonus (owner only)
(define-public (set-seasonal-bonus (active bool) (multiplier uint))
  (begin
    (asserts! (is-contract-owner) err-owner-only)
    (asserts! (and (>= multiplier u100) (<= multiplier u300)) err-invalid-params)
    (var-set seasonal-bonus-active active)
    (var-set seasonal-bonus-multiplier multiplier)
    (ok true)
  )
)

;; Deactivate farmer account (owner only)
(define-public (deactivate-farmer (farmer principal))
  (let
    (
      (farmer-data (unwrap! (map-get? farmers farmer) err-not-found))
    )
    (asserts! (is-contract-owner) err-owner-only)
    (map-set farmers farmer (merge farmer-data { active: false }))
    (ok true)
  )
)

;; Batch verify practices
(define-public (batch-verify (practice-ids (list 10 uint)) (approvals (list 10 bool)))
  (begin
    (asserts! (is-authorized-verifier tx-sender) err-not-verifier)
    (ok (map verify-practice-internal practice-ids approvals))
  )
)

(define-private (verify-practice-internal (practice-id uint) (approved bool))
  (match (verify-practice practice-id approved)
    success true
    error false
  )
)

;; Read-only Functions

(define-read-only (get-farmer-info (farmer principal))
  (ok (map-get? farmers farmer))
)

(define-read-only (get-practice-info (practice-id uint))
  (ok (map-get? practices practice-id))
)

(define-read-only (get-farmer-balance (farmer principal))
  (ok (map-get? farmer-balances farmer))
)

(define-read-only (get-verifier-info (verifier principal))
  (ok (map-get? verifiers verifier))
)

(define-read-only (get-total-farmers)
  (ok (var-get total-farmers))
)

(define-read-only (get-total-practices)
  (ok (var-get total-practices-submitted))
)

(define-read-only (get-total-tokens-distributed)
  (ok (var-get total-tokens-distributed))
)

(define-read-only (get-practice-count-by-type (practice-type uint))
  (ok (default-to u0 (map-get? practice-type-counts practice-type)))
)

(define-read-only (calculate-potential-reward (practice-type uint) (impact-level uint))
  (ok (calculate-token-reward practice-type impact-level))
)

(define-read-only (is-farmer-registered (farmer principal))
  (ok (is-some (map-get? farmers farmer)))
)

(define-read-only (is-verifier (verifier principal))
  (ok (is-authorized-verifier verifier))
)

(define-read-only (get-farmer-practice-id (farmer principal) (index uint))
  (ok (map-get? farmer-practice-ids { farmer: farmer, index: index }))
)

(define-read-only (get-seasonal-bonus-status)
  (ok {
    active: (var-get seasonal-bonus-active),
    multiplier: (var-get seasonal-bonus-multiplier)
  })
)

(define-read-only (get-contract-stats)
  (ok {
    total-farmers: (var-get total-farmers),
    total-practices: (var-get total-practices-submitted),
    total-tokens: (var-get total-tokens-distributed),
    initialized: (var-get contract-initialized)
  })
)

;; title: farming-rewards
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

