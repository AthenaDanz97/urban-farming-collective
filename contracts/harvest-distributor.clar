;; Harvest Distributor Contract
;; Automates crop distribution based on member contributions, tracks seasonal yields and quality metrics,
;; manages subscription-based produce delivery, and calculates fair pricing for community-supported agriculture shares.

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_NOT_AUTHORIZED (err u200))
(define-constant ERR_HARVEST_NOT_FOUND (err u201))
(define-constant ERR_INVALID_QUALITY_SCORE (err u202))
(define-constant ERR_INSUFFICIENT_HARVEST (err u203))
(define-constant ERR_MEMBER_NOT_FOUND (err u204))
(define-constant ERR_SUBSCRIPTION_NOT_FOUND (err u205))
(define-constant ERR_INVALID_SUBSCRIPTION (err u206))
(define-constant ERR_DISTRIBUTION_COMPLETE (err u207))
(define-constant ERR_INVALID_PRICE (err u208))
(define-constant MIN_QUALITY_SCORE u1)
(define-constant MAX_QUALITY_SCORE u10)
(define-constant BASE_PRICE_PER_KG u100) ;; Base price in microSTX
(define-constant SEASON_LENGTH u2190) ;; ~90 days in blocks (assuming 10min blocks)

;; Data Variables
(define-data-var next-harvest-id uint u1)
(define-data-var current-season uint u1)
(define-data-var total-harvests uint u0)
(define-data-var distribution-fee uint u3) ;; 3% distribution fee
(define-data-var next-subscription-id uint u1)

;; Data Maps
(define-map harvests
  uint
  {
    crop-type: (string-ascii 30),
    farmer: principal,
    quantity-kg: uint,
    quality-score: uint,
    harvest-date: uint,
    season: uint,
    price-per-kg: uint,
    total-distributed: uint,
    is-organic: bool,
    location: (string-ascii 50),
    notes: (string-ascii 200)
  }
)

(define-map member-contributions
  { member: principal, season: uint }
  {
    labor-hours: uint,
    financial-contribution: uint,
    resource-sharing-score: uint,
    total-contribution-points: uint,
    allocation-percentage: uint
  }
)

(define-map seasonal-distributions
  { season: uint, member: principal }
  {
    allocated-kg: uint,
    received-kg: uint,
    total-value: uint,
    deliveries-completed: uint,
    preference-crops: (list 5 (string-ascii 30))
  }
)

(define-map csa-subscriptions
  uint
  {
    subscriber: principal,
    subscription-type: (string-ascii 20),
    weekly-kg: uint,
    start-season: uint,
    duration-seasons: uint,
    price-per-season: uint,
    delivery-address: (string-ascii 100),
    dietary-preferences: (list 3 (string-ascii 20)),
    is-active: bool,
    created-at: uint
  }
)

(define-map market-pricing
  { crop-type: (string-ascii 30), season: uint }
  {
    base-price: uint,
    quality-multiplier: uint,
    supply-demand-factor: uint,
    organic-premium: uint,
    current-price: uint
  }
)

(define-map harvest-allocations
  { harvest-id: uint, member: principal }
  {
    allocated-kg: uint,
    pickup-scheduled: uint,
    is-delivered: bool,
    delivery-rating: uint
  }
)

;; Private Functions
(define-private (calculate-contribution-points (labor uint) (financial uint) (sharing-score uint))
  (+ (* labor u2) financial (* sharing-score u3))
)

(define-private (calculate-quality-price (base-price uint) (quality-score uint) (is-organic bool))
  (let (
    (quality-multiplier (+ u80 (* quality-score u2))) ;; 80-100% based on quality
    (organic-bonus (if is-organic u20 u0))
  )
    (/ (* base-price (+ quality-multiplier organic-bonus)) u100)
  )
)

(define-private (update-market-pricing (crop-type (string-ascii 30)) (season uint) (new-supply uint))
  (let (
    (current-pricing (default-to
      { base-price: BASE_PRICE_PER_KG, quality-multiplier: u100, supply-demand-factor: u100, organic-premium: u20, current-price: BASE_PRICE_PER_KG }
      (map-get? market-pricing { crop-type: crop-type, season: season })
    ))
    (supply-factor (if (> new-supply u1000) u90 u110)) ;; Decrease price if oversupply
  )
    (map-set market-pricing { crop-type: crop-type, season: season }
      (merge current-pricing
        {
          supply-demand-factor: supply-factor,
          current-price: (/ (* (get base-price current-pricing) supply-factor) u100)
        }
      )
    )
    (ok true)
  )
)

(define-private (calculate-member-allocation (member principal) (season uint) (total-harvest uint))
  (match (map-get? member-contributions { member: member, season: season })
    contribution-data
      (/ (* total-harvest (get allocation-percentage contribution-data)) u100)
    u0
  )
)

;; Public Functions

;; Record a new harvest
(define-public (record-harvest (crop-type (string-ascii 30)) (quantity-kg uint) (quality-score uint) (is-organic bool) (location (string-ascii 50)) (notes (string-ascii 200)))
  (let (
    (harvest-id (var-get next-harvest-id))
    (current-season-id (var-get current-season))
  )
    (asserts! (and (>= quality-score MIN_QUALITY_SCORE) (<= quality-score MAX_QUALITY_SCORE)) ERR_INVALID_QUALITY_SCORE)
    (asserts! (> quantity-kg u0) (err u300))
    (asserts! (> (len crop-type) u0) (err u301))
    
    (map-set harvests harvest-id
      {
        crop-type: crop-type,
        farmer: tx-sender,
        quantity-kg: quantity-kg,
        quality-score: quality-score,
        harvest-date: stacks-block-height,
        season: current-season-id,
        price-per-kg: (calculate-quality-price BASE_PRICE_PER_KG quality-score is-organic),
        total-distributed: u0,
        is-organic: is-organic,
        location: location,
        notes: notes
      }
    )
    
    ;; Update market pricing
    (unwrap-panic (update-market-pricing crop-type current-season-id quantity-kg))
    
    (var-set next-harvest-id (+ harvest-id u1))
    (var-set total-harvests (+ (var-get total-harvests) u1))
    
    (ok harvest-id)
  )
)

;; Record member contributions for fair distribution
(define-public (record-contribution (member principal) (labor-hours uint) (financial-contribution uint) (resource-score uint))
  (let (
    (current-season-id (var-get current-season))
    (total-points (calculate-contribution-points labor-hours financial-contribution resource-score))
  )
    (asserts! (or (is-eq tx-sender member) (is-eq tx-sender CONTRACT_OWNER)) ERR_NOT_AUTHORIZED)
    
    (map-set member-contributions { member: member, season: current-season-id }
      {
        labor-hours: labor-hours,
        financial-contribution: financial-contribution,
        resource-sharing-score: resource-score,
        total-contribution-points: total-points,
        allocation-percentage: u0 ;; Will be calculated during distribution
      }
    )
    
    (ok true)
  )
)

;; Calculate fair distribution based on contributions
(define-public (calculate-distribution (harvest-id uint) (members (list 20 principal)))
  (let (
    (harvest (unwrap! (map-get? harvests harvest-id) ERR_HARVEST_NOT_FOUND))
    (current-season-id (get season harvest))
  )
    (asserts! (is-eq tx-sender (get farmer harvest)) ERR_NOT_AUTHORIZED)
    (asserts! (is-eq (get total-distributed harvest) u0) ERR_DISTRIBUTION_COMPLETE)
    
    ;; Calculate total contribution points for the season
    (let (
      (total-points (fold calculate-total-points members u0))
    )
      (if (> total-points u0)
        (begin
          ;; Distribute to each member based on their contribution percentage
          (map distribute-to-member members)
          (ok true)
        )
        (err u400)
      )
    )
  )
)

;; Helper function for fold operation
(define-private (calculate-total-points (member principal) (acc uint))
  (let (
    (contribution (map-get? member-contributions { member: member, season: (var-get current-season) }))
  )
    (match contribution
      contrib-data (+ acc (get total-contribution-points contrib-data))
      acc
    )
  )
)

;; Helper function for distribution
(define-private (distribute-to-member (member principal))
  (let (
    (current-season-id (var-get current-season))
    (contribution (map-get? member-contributions { member: member, season: current-season-id }))
  )
    (match contribution
      contrib-data
        (map-set seasonal-distributions { season: current-season-id, member: member }
          {
            allocated-kg: u0, ;; Will be set based on specific harvest allocation
            received-kg: u0,
            total-value: u0,
            deliveries-completed: u0,
            preference-crops: (list)
          }
        )
      false
    )
  )
)

;; Create CSA subscription
(define-public (create-csa-subscription (subscription-type (string-ascii 20)) (weekly-kg uint) (duration-seasons uint) (delivery-address (string-ascii 100)))
  (let (
    (subscription-id (var-get next-subscription-id))
    (price-per-season (* weekly-kg BASE_PRICE_PER_KG u12)) ;; Assuming ~12 weeks per season
  )
    (asserts! (> weekly-kg u0) ERR_INVALID_SUBSCRIPTION)
    (asserts! (> duration-seasons u0) ERR_INVALID_SUBSCRIPTION)
    (asserts! (> (len delivery-address) u0) ERR_INVALID_SUBSCRIPTION)
    
    (map-set csa-subscriptions subscription-id
      {
        subscriber: tx-sender,
        subscription-type: subscription-type,
        weekly-kg: weekly-kg,
        start-season: (var-get current-season),
        duration-seasons: duration-seasons,
        price-per-season: price-per-season,
        delivery-address: delivery-address,
        dietary-preferences: (list),
        is-active: true,
        created-at: stacks-block-height
      }
    )
    
    (var-set next-subscription-id (+ subscription-id u1))
    (ok subscription-id)
  )
)

;; Distribute harvest to specific member
(define-public (distribute-harvest (harvest-id uint) (member principal) (quantity uint))
  (let (
    (harvest (unwrap! (map-get? harvests harvest-id) ERR_HARVEST_NOT_FOUND))
    (remaining (- (get quantity-kg harvest) (get total-distributed harvest)))
  )
    (asserts! (is-eq tx-sender (get farmer harvest)) ERR_NOT_AUTHORIZED)
    (asserts! (<= quantity remaining) ERR_INSUFFICIENT_HARVEST)
    
    ;; Update harvest distribution tracking
    (map-set harvests harvest-id
      (merge harvest { total-distributed: (+ (get total-distributed harvest) quantity) })
    )
    
    ;; Record allocation for member
    (map-set harvest-allocations { harvest-id: harvest-id, member: member }
      {
        allocated-kg: quantity,
        pickup-scheduled: (+ stacks-block-height u144), ;; Schedule pickup in ~24 hours
        is-delivered: false,
        delivery-rating: u0
      }
    )
    
    (ok true)
  )
)

;; Update pricing based on market conditions
(define-public (update-pricing (crop-type (string-ascii 30)) (new-base-price uint))
  (let (
    (current-season-id (var-get current-season))
  )
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
    (asserts! (> new-base-price u0) ERR_INVALID_PRICE)
    
    (map-set market-pricing { crop-type: crop-type, season: current-season-id }
      {
        base-price: new-base-price,
        quality-multiplier: u100,
        supply-demand-factor: u100,
        organic-premium: u20,
        current-price: new-base-price
      }
    )
    
    (ok true)
  )
)

;; Advance to next season
(define-public (advance-season)
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_NOT_AUTHORIZED)
    (var-set current-season (+ (var-get current-season) u1))
    (ok (var-get current-season))
  )
)

;; Confirm delivery and rate service
(define-public (confirm-delivery (harvest-id uint) (rating uint))
  (let (
    (allocation (unwrap! (map-get? harvest-allocations { harvest-id: harvest-id, member: tx-sender }) ERR_HARVEST_NOT_FOUND))
  )
    (asserts! (<= rating u5) (err u500))
    (asserts! (not (get is-delivered allocation)) (err u501))
    
    (map-set harvest-allocations { harvest-id: harvest-id, member: tx-sender }
      (merge allocation
        {
          is-delivered: true,
          delivery-rating: rating
        }
      )
    )
    
    (ok true)
  )
)

;; Read-only functions
(define-read-only (get-harvest (harvest-id uint))
  (map-get? harvests harvest-id)
)

(define-read-only (get-member-contribution (member principal) (season uint))
  (map-get? member-contributions { member: member, season: season })
)

(define-read-only (get-csa-subscription (subscription-id uint))
  (map-get? csa-subscriptions subscription-id)
)

(define-read-only (get-market-price (crop-type (string-ascii 30)) (season uint))
  (map-get? market-pricing { crop-type: crop-type, season: season })
)

(define-read-only (get-seasonal-distribution (member principal) (season uint))
  (map-get? seasonal-distributions { season: season, member: member })
)

(define-read-only (get-platform-stats)
  {
    total-harvests: (var-get total-harvests),
    current-season: (var-get current-season),
    next-harvest-id: (var-get next-harvest-id),
    next-subscription-id: (var-get next-subscription-id)
  }
)
