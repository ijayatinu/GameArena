;; GameArena - Quadratic Tournament Support System
;; A tournament platform where support costs increase quadratically

;; Constants
(define-constant arena-master tx-sender)
(define-constant err-master-only (err u400))
(define-constant err-tournament-not-found (err u401))
(define-constant err-tournament-exists (err u402))
(define-constant err-insufficient-tokens (err u403))
(define-constant err-registration-closed (err u404))
(define-constant err-invalid-support-level (err u405))
(define-constant err-already-supported (err u406))

;; Data Variables
(define-data-var tournament-counter uint u0)

;; Data Maps
(define-map tournaments
  { tournament-id: uint }
  {
    event-name: (string-ascii 128),
    event-details: (string-ascii 512),
    organizer: principal,
    end-registration-block: uint,
    total-supporters: uint,
    is-accepting: bool
  }
)

(define-map supporters
  { tournament-id: uint, supporter: principal }
  {
    support-level: uint,
    stake-paid: uint
  }
)

(define-map tournament-support
  { tournament-id: uint }
  { support-total: uint }
)

;; Private Functions
(define-private (calculate-support-stake (support-level uint))
  (* support-level support-level)
)

(define-private (is-tournament-accepting (tournament-id uint))
  (match (map-get? tournaments { tournament-id: tournament-id })
    tournament-data
    (and 
      (get is-accepting tournament-data)
      (< burn-block-height (get end-registration-block tournament-data))
    )
    false
  )
)

;; Public Functions

;; Organize a new tournament
(define-public (organize-tournament (event-name (string-ascii 128)) (event-details (string-ascii 512)) (registration-duration uint))
  (let
    (
      (tournament-id (+ (var-get tournament-counter) u1))
      (end-registration-block (+ burn-block-height registration-duration))
    )
    (asserts! (> (len event-name) u0) err-invalid-support-level)
    (asserts! (> registration-duration u0) err-invalid-support-level)
    
    (map-set tournaments
      { tournament-id: tournament-id }
      {
        event-name: event-name,
        event-details: event-details,
        organizer: tx-sender,
        end-registration-block: end-registration-block,
        total-supporters: u0,
        is-accepting: true
      }
    )
    
    (map-set tournament-support
      { tournament-id: tournament-id }
      { support-total: u0 }
    )
    
    (var-set tournament-counter tournament-id)
    (ok tournament-id)
  )
)

;; Support a tournament
(define-public (support-tournament (tournament-id uint) (support-level uint))
  (let
    (
      (stake (calculate-support-stake support-level))
      (existing-support (map-get? supporters { tournament-id: tournament-id, supporter: tx-sender }))
      (tournament-data (unwrap! (map-get? tournaments { tournament-id: tournament-id }) err-tournament-not-found))
    )
    (asserts! (> support-level u0) err-invalid-support-level)
    (asserts! (is-tournament-accepting tournament-id) err-registration-closed)
    (asserts! (is-none existing-support) err-already-supported)
    (asserts! (>= (stx-get-balance tx-sender) stake) err-insufficient-tokens)
    
    ;; Transfer STX as stake for support
    (try! (stx-transfer? stake tx-sender arena-master))
    
    ;; Record the support
    (map-set supporters
      { tournament-id: tournament-id, supporter: tx-sender }
      {
        support-level: support-level,
        stake-paid: stake
      }
    )
    
    ;; Update tournament support total
    (match (map-get? tournament-support { tournament-id: tournament-id })
      current-support
      (map-set tournament-support
        { tournament-id: tournament-id }
        { support-total: (+ (get support-total current-support) support-level) }
      )
      (map-set tournament-support
        { tournament-id: tournament-id }
        { support-total: support-level }
      )
    )
    
    ;; Update total supporters count in tournament
    (map-set tournaments
      { tournament-id: tournament-id }
      (merge tournament-data { total-supporters: (+ (get total-supporters tournament-data) support-level) })
    )
    
    (ok stake)
  )
)

;; End tournament registration (only organizer can end)
(define-public (end-registration (tournament-id uint))
  (let
    (
      (tournament-data (unwrap! (map-get? tournaments { tournament-id: tournament-id }) err-tournament-not-found))
    )
    (asserts! (is-eq tx-sender (get organizer tournament-data)) err-master-only)
    (asserts! (get is-accepting tournament-data) err-tournament-not-found)
    
    (map-set tournaments
      { tournament-id: tournament-id }
      (merge tournament-data { is-accepting: false })
    )
    (ok true)
  )
)

;; Read-only Functions

;; Get tournament details
(define-read-only (get-tournament (tournament-id uint))
  (map-get? tournaments { tournament-id: tournament-id })
)

;; Get support details for a supporter on a tournament
(define-read-only (get-support (tournament-id uint) (supporter principal))
  (map-get? supporters { tournament-id: tournament-id, supporter: supporter })
)

;; Get total support for a tournament
(define-read-only (get-tournament-support (tournament-id uint))
  (map-get? tournament-support { tournament-id: tournament-id })
)

;; Get current tournament counter
(define-read-only (get-tournament-counter)
  (var-get tournament-counter)
)

;; Calculate stake for a given support level
(define-read-only (get-support-stake (support-level uint))
  (calculate-support-stake support-level)
)

;; Check if tournament is accepting supporters
(define-read-only (is-tournament-registration-active (tournament-id uint))
  (is-tournament-accepting tournament-id)
)

;; Get arena master address
(define-read-only (get-arena-master)
  arena-master
)