;; Data Quality Verification Smart Contract
;; Manages data quality scores, verification, and reputation system

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-score (err u103))
(define-constant err-already-exists (err u104))
(define-constant err-insufficient-reputation (err u105))
(define-constant err-invalid-threshold (err u106))

;; Data Variables
(define-data-var quality-threshold uint u70)
(define-data-var min-verifier-reputation uint u50)
(define-data-var verification-reward uint u10)
(define-data-var dataset-counter uint u0)

;; Data Maps
(define-map datasets
  { dataset-id: uint }
  {
    owner: principal,
    hash: (string-ascii 64),
    quality-score: uint,
    verification-count: uint,
    total-score: uint,
    verified: bool,
    timestamp: uint
  }
)

(define-map verifiers
  { verifier: principal }
  {
    reputation: uint,
    verified-count: uint,
    total-contributions: uint,
    active: bool
  }
)

(define-map dataset-verifications
  { dataset-id: uint, verifier: principal }
  { score: uint, timestamp: uint, comment: (string-utf8 256) }
)

(define-map user-datasets
  { owner: principal, index: uint }
  { dataset-id: uint }
)

(define-map user-dataset-count
  { owner: principal }
  { count: uint }
)

;; Read-only functions
(define-read-only (get-dataset (dataset-id uint))
  (map-get? datasets { dataset-id: dataset-id })
)

(define-read-only (get-verifier (verifier principal))
  (map-get? verifiers { verifier: verifier })
)

(define-read-only (get-verification (dataset-id uint) (verifier principal))
  (map-get? dataset-verifications { dataset-id: dataset-id, verifier: verifier })
)

(define-read-only (get-quality-threshold)
  (ok (var-get quality-threshold))
)

(define-read-only (get-dataset-counter)
  (ok (var-get dataset-counter))
)

(define-read-only (get-user-dataset-count (owner principal))
  (default-to { count: u0 } (map-get? user-dataset-count { owner: owner }))
)

(define-read-only (is-dataset-verified (dataset-id uint))
  (match (get-dataset dataset-id)
    dataset (ok (get verified dataset))
    (err err-not-found)
  )
)

(define-read-only (calculate-average-score (dataset-id uint))
  (match (get-dataset dataset-id)
    dataset 
      (if (> (get verification-count dataset) u0)
        (ok (/ (get total-score dataset) (get verification-count dataset)))
        (ok u0)
      )
    (err err-not-found)
  )
)

;; Private functions
(define-private (is-valid-score (score uint))
  (and (>= score u0) (<= score u100))
)

(define-private (update-verifier-reputation (verifier principal) (points uint))
  (let ((current-verifier (default-to 
          { reputation: u0, verified-count: u0, total-contributions: u0, active: true }
          (get-verifier verifier))))
    (map-set verifiers
      { verifier: verifier }
      (merge current-verifier {
        reputation: (+ (get reputation current-verifier) points),
        verified-count: (+ (get verified-count current-verifier) u1),
        total-contributions: (+ (get total-contributions current-verifier) points)
      })
    )
  )
)

;; Public functions
(define-public (register-dataset (hash (string-ascii 64)) (initial-score uint))
  (let ((new-id (+ (var-get dataset-counter) u1))
        (owner-count (get count (get-user-dataset-count tx-sender))))
    (asserts! (is-valid-score initial-score) err-invalid-score)
    (map-set datasets
      { dataset-id: new-id }
      {
        owner: tx-sender,
        hash: hash,
        quality-score: initial-score,
        verification-count: u0,
        total-score: u0,
        verified: false,
        timestamp: block-height
      }
    )
    (map-set user-datasets
      { owner: tx-sender, index: owner-count }
      { dataset-id: new-id }
    )
    (map-set user-dataset-count
      { owner: tx-sender }
      { count: (+ owner-count u1) }
    )
    (var-set dataset-counter new-id)
    (ok new-id)
  )
)

(define-public (submit-verification (dataset-id uint) (score uint) (comment (string-utf8 256)))
  (let (
    (dataset (unwrap! (get-dataset dataset-id) err-not-found))
    (verifier-data (default-to 
      { reputation: u0, verified-count: u0, total-contributions: u0, active: true }
      (get-verifier tx-sender)))
    (existing-verification (get-verification dataset-id tx-sender))
  )
    (asserts! (is-valid-score score) err-invalid-score)
    (asserts! (>= (get reputation verifier-data) (var-get min-verifier-reputation)) err-insufficient-reputation)
    (asserts! (is-none existing-verification) err-already-exists)
    (asserts! (not (is-eq tx-sender (get owner dataset))) err-unauthorized)
    
    (let (
      (new-verification-count (+ (get verification-count dataset) u1))
      (new-total-score (+ (get total-score dataset) score))
      (new-avg-score (/ new-total-score new-verification-count))
      (is-verified (>= new-avg-score (var-get quality-threshold)))
    )
      (map-set dataset-verifications
        { dataset-id: dataset-id, verifier: tx-sender }
        { score: score, timestamp: block-height, comment: comment }
      )
      (map-set datasets
        { dataset-id: dataset-id }
        (merge dataset {
          verification-count: new-verification-count,
          total-score: new-total-score,
          quality-score: new-avg-score,
          verified: is-verified
        })
      )
      (update-verifier-reputation tx-sender (var-get verification-reward))
      (ok { verified: is-verified, new-score: new-avg-score })
    )
  )
)

(define-public (register-verifier)
  (let ((existing (get-verifier tx-sender)))
    (asserts! (is-none existing) err-already-exists)
    (map-set verifiers
      { verifier: tx-sender }
      { reputation: u50, verified-count: u0, total-contributions: u0, active: true }
    )
    (ok true)
  )
)

(define-public (update-verifier-status (verifier principal) (active bool))
  (let ((verifier-data (unwrap! (get-verifier verifier) err-not-found)))
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set verifiers
      { verifier: verifier }
      (merge verifier-data { active: active })
    )
    (ok true)
  )
)

(define-public (set-quality-threshold (new-threshold uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (and (>= new-threshold u0) (<= new-threshold u100)) err-invalid-threshold)
    (var-set quality-threshold new-threshold)
    (ok true)
  )
)

(define-public (set-min-verifier-reputation (new-min uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set min-verifier-reputation new-min)
    (ok true)
  )
)

(define-public (set-verification-reward (new-reward uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set verification-reward new-reward)
    (ok true)
  )
)

(define-public (award-reputation (verifier principal) (points uint))
  (let ((verifier-data (unwrap! (get-verifier verifier) err-not-found)))
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (update-verifier-reputation verifier points)
    (ok true)
  )
)

(define-public (update-dataset-hash (dataset-id uint) (new-hash (string-ascii 64)))
  (let ((dataset (unwrap! (get-dataset dataset-id) err-not-found)))
    (asserts! (is-eq tx-sender (get owner dataset)) err-unauthorized)
    (map-set datasets
      { dataset-id: dataset-id }
      (merge dataset { 
        hash: new-hash,
        timestamp: block-height,
        verified: false,
        verification-count: u0,
        total-score: u0
      })
    )
    (ok true)
  )
)