(define-map organizations
  { org-id: uint }
  {
    name: (string-ascii 100),
    sector: (string-ascii 50),
    manager: principal,
    active: bool
  }
)

(define-map performance-metrics
  { org-id: uint, metric-id: uint }
  {
    metric-name: (string-ascii 100),
    value: uint,
    period: (string-ascii 20),
    timestamp: uint
  }
)

(define-map peer-comparisons
  { org-id: uint, comparison-id: uint }
  {
    peer-org-id: uint,
    metric-category: (string-ascii 50),
    performance-gap: int,
    percentile-rank: uint
  }
)

(define-map improvement-roadmaps
  { org-id: uint, roadmap-id: uint }
  {
    focus-area: (string-ascii 100),
    best-practice: (string-ascii 200),
    target-improvement: uint,
    timeline: (string-ascii 50),
    status: (string-ascii 20)
  }
)

(define-data-var org-counter uint u0)
(define-data-var metric-counter uint u0)
(define-data-var comparison-counter uint u0)
(define-data-var roadmap-counter uint u0)

(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-value (err u103))

(define-public (register-organization (name (string-ascii 100)) (sector (string-ascii 50)))
  (let
    (
      (org-id (+ (var-get org-counter) u1))
    )
    (map-set organizations
      { org-id: org-id }
      {
        name: name,
        sector: sector,
        manager: tx-sender,
        active: true
      }
    )
    (var-set org-counter org-id)
    (ok org-id)
  )
)

(define-public (collect-metric 
  (org-id uint)
  (metric-name (string-ascii 100))
  (value uint)
  (period (string-ascii 20)))
  (let
    (
      (org (unwrap! (map-get? organizations { org-id: org-id }) err-not-found))
      (metric-id (+ (var-get metric-counter) u1))
    )
    (asserts! (is-eq tx-sender (get manager org)) err-unauthorized)
    (map-set performance-metrics
      { org-id: org-id, metric-id: metric-id }
      {
        metric-name: metric-name,
        value: value,
        period: period,
        timestamp: stacks-block-height
      }
    )
    (var-set metric-counter metric-id)
    (ok metric-id)
  )
)

(define-public (add-peer-comparison
  (org-id uint)
  (peer-org-id uint)
  (metric-category (string-ascii 50))
  (performance-gap int)
  (percentile-rank uint))
  (let
    (
      (org (unwrap! (map-get? organizations { org-id: org-id }) err-not-found))
      (comparison-id (+ (var-get comparison-counter) u1))
    )
    (asserts! (is-eq tx-sender (get manager org)) err-unauthorized)
    (asserts! (<= percentile-rank u100) err-invalid-value)
    (map-set peer-comparisons
      { org-id: org-id, comparison-id: comparison-id }
      {
        peer-org-id: peer-org-id,
        metric-category: metric-category,
        performance-gap: performance-gap,
        percentile-rank: percentile-rank
      }
    )
    (var-set comparison-counter comparison-id)
    (ok comparison-id)
  )
)

(define-public (create-improvement-roadmap
  (org-id uint)
  (focus-area (string-ascii 100))
  (best-practice (string-ascii 200))
  (target-improvement uint)
  (timeline (string-ascii 50)))
  (let
    (
      (org (unwrap! (map-get? organizations { org-id: org-id }) err-not-found))
      (roadmap-id (+ (var-get roadmap-counter) u1))
    )
    (asserts! (is-eq tx-sender (get manager org)) err-unauthorized)
    (map-set improvement-roadmaps
      { org-id: org-id, roadmap-id: roadmap-id }
      {
        focus-area: focus-area,
        best-practice: best-practice,
        target-improvement: target-improvement,
        timeline: timeline,
        status: "planned"
      }
    )
    (var-set roadmap-counter roadmap-id)
    (ok roadmap-id)
  )
)

(define-public (update-roadmap-status (org-id uint) (roadmap-id uint) (new-status (string-ascii 20)))
  (let
    (
      (org (unwrap! (map-get? organizations { org-id: org-id }) err-not-found))
      (roadmap (unwrap! (map-get? improvement-roadmaps { org-id: org-id, roadmap-id: roadmap-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get manager org)) err-unauthorized)
    (map-set improvement-roadmaps
      { org-id: org-id, roadmap-id: roadmap-id }
      (merge roadmap { status: new-status })
    )
    (ok true)
  )
)

(define-read-only (get-organization (org-id uint))
  (map-get? organizations { org-id: org-id })
)

(define-read-only (get-metric (org-id uint) (metric-id uint))
  (map-get? performance-metrics { org-id: org-id, metric-id: metric-id })
)

(define-read-only (get-comparison (org-id uint) (comparison-id uint))
  (map-get? peer-comparisons { org-id: org-id, comparison-id: comparison-id })
)

(define-read-only (get-roadmap (org-id uint) (roadmap-id uint))
  (map-get? improvement-roadmaps { org-id: org-id, roadmap-id: roadmap-id })
)

