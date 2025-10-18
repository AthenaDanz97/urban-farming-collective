;; Resource Sharing Contract
;; Manages shared farming resources like tools, seeds, and equipment among community members.
;; Tracks resource usage, implements fair allocation algorithms, handles rental agreements,
;; and maintains equipment maintenance schedules.

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u100))
(define-constant ERR_RESOURCE_NOT_FOUND (err u101))
(define-constant ERR_RESOURCE_UNAVAILABLE (err u102))
(define-constant ERR_INVALID_DURATION (err u103))
(define-constant ERR_INSUFFICIENT_CONTRIBUTION (err u104))
(define-constant ERR_ALREADY_BORROWED (err u105))
(define-constant ERR_NOT_BORROWER (err u106))
(define-constant ERR_MAINTENANCE_PERIOD (err u107))
(define-constant MAX_RENTAL_DURATION u1440) ;; 24 hours in minutes
(define-constant MIN_CONTRIBUTION_SCORE u10)

;; Data Variables
(define-data-var next-resource-id uint u1)
(define-data-var total-resources uint u0)
(define-data-var platform-fee uint u5) ;; 5% platform fee

;; Data Maps
(define-map resources
  uint
  {
    name: (string-ascii 50),
    category: (string-ascii 20),
    description: (string-ascii 200),
    owner: principal,
    condition-score: uint,
    rental-price-per-hour: uint,
    is-available: bool,
    maintenance-until: uint,
    total-rentals: uint,
    created-at: uint
  }
)

(define-map member-profiles
  principal
  {
    contribution-score: uint,
    total-borrows: uint,
    total-lends: uint,
    reputation-score: uint,
    joined-at: uint,
    is-active: bool
  }
)

(define-map active-rentals
  uint
  {
    borrower: principal,
    resource-id: uint,
    start-time: uint,
    end-time: uint,
    total-cost: uint,
    is-returned: bool
  }
)

(define-map rental-history
  { resource-id: uint, rental-id: uint }
  {
    borrower: principal,
    start-time: uint,
    end-time: uint,
    actual-return-time: uint,
    rating: uint,
    cost: uint
  }
)

(define-map allocation-queue
  uint
  {
    requester: principal,
    resource-id: uint,
    requested-duration: uint,
    priority-score: uint,
    request-time: uint,
    status: (string-ascii 20)
  }
)

;; Private Functions
(define-private (calculate-priority-score (member principal) (resource-id uint))
  (let (
    (profile (default-to
      { contribution-score: u0, total-borrows: u0, total-lends: u0, reputation-score: u50, joined-at: stacks-block-height, is-active: true }
      (map-get? member-profiles member)
    ))
  )
    (+ 
      (get contribution-score profile)
      (get reputation-score profile)
      (if (> (get total-lends profile) u0) u20 u0)
      (if (< (get total-borrows profile) u5) u10 u0)
    )
  )
)

(define-private (update-member-stats (member principal) (action (string-ascii 15)))
  (let (
    (current-profile (default-to
      { contribution-score: MIN_CONTRIBUTION_SCORE, total-borrows: u0, total-lends: u0, reputation-score: u50, joined-at: stacks-block-height, is-active: true }
      (map-get? member-profiles member)
    ))
  )
    (begin
      (if (is-eq action "borrow")
        (map-set member-profiles member
          (merge current-profile
            {
              total-borrows: (+ (get total-borrows current-profile) u1),
              contribution-score: (+ (get contribution-score current-profile) u5)
            }
          )
        )
        (if (is-eq action "lend")
          (map-set member-profiles member
            (merge current-profile
              {
                total-lends: (+ (get total-lends current-profile) u1),
                contribution-score: (+ (get contribution-score current-profile) u10),
                reputation-score: (if (> (+ (get reputation-score current-profile) u2) u100) u100 (+ (get reputation-score current-profile) u2))
              }
            )
          )
          true
        )
      )
      (ok true)
    )
  )
)

(define-private (is-resource-available (resource-id uint))
  (match (map-get? resources resource-id)
    resource-data
      (and
        (get is-available resource-data)
(or (is-eq (get maintenance-until resource-data) u0) (> (get maintenance-until resource-data) stacks-block-height))
      )
    false
  )
)

;; Public Functions

;; Register a new resource
(define-public (register-resource (name (string-ascii 50)) (category (string-ascii 20)) (description (string-ascii 200)) (rental-price uint))
  (let (
    (resource-id (var-get next-resource-id))
  )
    (asserts! (> (len name) u0) (err u200))
    (asserts! (> rental-price u0) (err u201))
    
    (map-set resources resource-id
      {
        name: name,
        category: category,
        description: description,
        owner: tx-sender,
        condition-score: u100,
        rental-price-per-hour: rental-price,
        is-available: true,
        maintenance-until: u0,
        total-rentals: u0,
        created-at: stacks-block-height
      }
    )
    
    (var-set next-resource-id (+ resource-id u1))
    (var-set total-resources (+ (var-get total-resources) u1))
    (unwrap-panic (update-member-stats tx-sender "lend"))
    
    (ok resource-id)
  )
)

;; Request access to a resource
(define-public (request-resource (resource-id uint) (duration uint))
  (let (
    (resource (unwrap! (map-get? resources resource-id) ERR_RESOURCE_NOT_FOUND))
    (member-profile (map-get? member-profiles tx-sender))
    (priority (calculate-priority-score tx-sender resource-id))
  )
    (asserts! (< duration MAX_RENTAL_DURATION) ERR_INVALID_DURATION)
    (asserts! (>= priority MIN_CONTRIBUTION_SCORE) ERR_INSUFFICIENT_CONTRIBUTION)
    (asserts! (get is-available resource) ERR_RESOURCE_UNAVAILABLE)
    (asserts! (or (is-eq (get maintenance-until resource) u0) (> (get maintenance-until resource) stacks-block-height)) ERR_MAINTENANCE_PERIOD)
    
    (map-set allocation-queue resource-id
      {
        requester: tx-sender,
        resource-id: resource-id,
        requested-duration: duration,
        priority-score: priority,
        request-time: stacks-block-height,
        status: "pending"
      }
    )
    
    (ok true)
  )
)

;; Allocate resource based on fair allocation algorithm
(define-public (allocate-resource (resource-id uint) (borrower principal) (duration uint))
  (let (
    (resource (unwrap! (map-get? resources resource-id) ERR_RESOURCE_NOT_FOUND))
    (rental-id resource-id) ;; Simplified for this example
    (total-cost (* (get rental-price-per-hour resource) (/ duration u60)))
  )
    (asserts! (or (is-eq tx-sender (get owner resource)) (is-eq tx-sender CONTRACT_OWNER)) ERR_NOT_AUTHORIZED)
    (asserts! (get is-available resource) ERR_RESOURCE_UNAVAILABLE)
    
    ;; Update resource availability
    (map-set resources resource-id
      (merge resource { is-available: false, total-rentals: (+ (get total-rentals resource) u1) })
    )
    
    ;; Create rental record
    (map-set active-rentals rental-id
      {
        borrower: borrower,
        resource-id: resource-id,
        start-time: stacks-block-height,
        end-time: (+ stacks-block-height duration),
        total-cost: total-cost,
        is-returned: false
      }
    )
    
    ;; Update allocation queue status
    (map-set allocation-queue resource-id
      (merge (unwrap-panic (map-get? allocation-queue resource-id))
        { status: "allocated" }
      )
    )
    
    (unwrap-panic (update-member-stats borrower "borrow"))
    (ok rental-id)
  )
)

;; Return a borrowed resource
(define-public (return-resource (rental-id uint) (condition-score uint) (rating uint))
  (let (
    (rental (unwrap! (map-get? active-rentals rental-id) ERR_RESOURCE_NOT_FOUND))
    (resource (unwrap! (map-get? resources (get resource-id rental)) ERR_RESOURCE_NOT_FOUND))
  )
    (asserts! (is-eq tx-sender (get borrower rental)) ERR_NOT_BORROWER)
    (asserts! (not (get is-returned rental)) ERR_RESOURCE_NOT_FOUND)
    (asserts! (<= condition-score u100) (err u300))
    (asserts! (<= rating u5) (err u301))
    
    ;; Mark rental as returned
    (map-set active-rentals rental-id
      (merge rental { is-returned: true })
    )
    
    ;; Update resource availability and condition
    (map-set resources (get resource-id rental)
      (merge resource
        {
          is-available: true,
          condition-score: (if (> (+ (get condition-score resource) (/ condition-score u10)) u100) u100 (+ (get condition-score resource) (/ condition-score u10)))
        }
      )
    )
    
    ;; Record in rental history
    (map-set rental-history
      { resource-id: (get resource-id rental), rental-id: rental-id }
      {
        borrower: (get borrower rental),
        start-time: (get start-time rental),
        end-time: (get end-time rental),
        actual-return-time: stacks-block-height,
        rating: rating,
        cost: (get total-cost rental)
      }
    )
    
    ;; Update member reputation based on timely return
    (begin
      (if (<= stacks-block-height (get end-time rental))
        (unwrap-panic (update-member-stats tx-sender "return"))
        true
      )
      (ok true)
    )
  )
)

;; Schedule maintenance for equipment
(define-public (schedule-maintenance (resource-id uint) (maintenance-duration uint))
  (let (
    (resource (unwrap! (map-get? resources resource-id) ERR_RESOURCE_NOT_FOUND))
  )
    (asserts! (is-eq tx-sender (get owner resource)) ERR_NOT_AUTHORIZED)
    (asserts! (get is-available resource) ERR_RESOURCE_UNAVAILABLE)
    
    (map-set resources resource-id
      (merge resource
        {
          is-available: false,
          maintenance-until: (+ stacks-block-height maintenance-duration)
        }
      )
    )
    
    (ok true)
  )
)

;; Complete maintenance and make resource available
(define-public (complete-maintenance (resource-id uint))
  (let (
    (resource (unwrap! (map-get? resources resource-id) ERR_RESOURCE_NOT_FOUND))
  )
    (asserts! (is-eq tx-sender (get owner resource)) ERR_NOT_AUTHORIZED)
    (asserts! (>= stacks-block-height (get maintenance-until resource)) (err u400))
    
    (map-set resources resource-id
      (merge resource
        {
          is-available: true,
          maintenance-until: u0,
          condition-score: u100
        }
      )
    )
    
    (ok true)
  )
)

;; Read-only functions
(define-read-only (get-resource (resource-id uint))
  (map-get? resources resource-id)
)

(define-read-only (get-member-profile (member principal))
  (map-get? member-profiles member)
)

(define-read-only (get-active-rental (rental-id uint))
  (map-get? active-rentals rental-id)
)

(define-read-only (get-platform-stats)
  {
    total-resources: (var-get total-resources),
    next-resource-id: (var-get next-resource-id),
    platform-fee: (var-get platform-fee)
  }
)
