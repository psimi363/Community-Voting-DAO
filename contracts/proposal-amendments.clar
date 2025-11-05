(define-constant ERR_NOT_AUTHORIZED (err u300))
(define-constant ERR_PROPOSAL_NOT_FOUND (err u301))
(define-constant ERR_AMENDMENT_WINDOW_CLOSED (err u302))
(define-constant ERR_NO_AMENDMENT_FOUND (err u303))
(define-constant ERR_INVALID_AMENDMENT (err u304))

(define-data-var grace-period-blocks uint u144)

(define-map proposal-amendments
  uint
  {
    original-title: (string-ascii 100),
    original-description: (string-ascii 500),
    current-title: (string-ascii 100),
    current-description: (string-ascii 500),
    amendment-count: uint,
    last-amended-block: uint,
    proposer: principal,
    start-block: uint
  }
)

(define-map amendment-history
  { proposal-id: uint, amendment-id: uint }
  {
    previous-title: (string-ascii 100),
    previous-description: (string-ascii 500),
    new-title: (string-ascii 100),
    new-description: (string-ascii 500),
    amended-at-block: uint,
    reason: (string-ascii 200)
  }
)

(define-public (register-proposal 
  (proposal-id uint) 
  (title (string-ascii 100)) 
  (description (string-ascii 500))
  (proposer principal)
  (start-block uint)
)
  (ok (map-set proposal-amendments proposal-id {
    original-title: title,
    original-description: description,
    current-title: title,
    current-description: description,
    amendment-count: u0,
    last-amended-block: stacks-block-height,
    proposer: proposer,
    start-block: start-block
  }))
)

(define-public (amend-proposal
  (proposal-id uint)
  (new-title (string-ascii 100))
  (new-description (string-ascii 500))
  (reason (string-ascii 200))
)
  (let (
    (amendment-data (unwrap! (map-get? proposal-amendments proposal-id) ERR_NO_AMENDMENT_FOUND))
    (proposer (get proposer amendment-data))
    (start-block (get start-block amendment-data))
    (current-block stacks-block-height)
    (new-amendment-id (+ (get amendment-count amendment-data) u1))
  )
    (asserts! (is-eq tx-sender proposer) ERR_NOT_AUTHORIZED)
    (asserts! (< current-block (+ start-block (var-get grace-period-blocks))) ERR_AMENDMENT_WINDOW_CLOSED)
    (asserts! (or (not (is-eq new-title (get current-title amendment-data)))
                  (not (is-eq new-description (get current-description amendment-data))))
              ERR_INVALID_AMENDMENT)
    
    (map-set amendment-history 
      { proposal-id: proposal-id, amendment-id: new-amendment-id }
      {
        previous-title: (get current-title amendment-data),
        previous-description: (get current-description amendment-data),
        new-title: new-title,
        new-description: new-description,
        amended-at-block: current-block,
        reason: reason
      }
    )
    
    (ok (map-set proposal-amendments proposal-id
      (merge amendment-data {
        current-title: new-title,
        current-description: new-description,
        amendment-count: new-amendment-id,
        last-amended-block: current-block
      })
    ))
  )
)

(define-read-only (get-proposal-amendments (proposal-id uint))
  (map-get? proposal-amendments proposal-id)
)

(define-read-only (get-amendment-details (proposal-id uint) (amendment-id uint))
  (map-get? amendment-history { proposal-id: proposal-id, amendment-id: amendment-id })
)

(define-read-only (get-grace-period)
  (var-get grace-period-blocks)
)

(define-read-only (is-within-grace-period (proposal-start-block uint))
  (< stacks-block-height (+ proposal-start-block (var-get grace-period-blocks)))
)
