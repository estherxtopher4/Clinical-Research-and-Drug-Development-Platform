;; Data Sharing and Adverse Events Contract
;; Enables secure data sharing and manages adverse event reporting for post-market surveillance

;; Error constants
(define-constant ERR-NOT-AUTHORIZED (err u500))
(define-constant ERR-DATA-REQUEST-NOT-FOUND (err u501))
(define-constant ERR-INVALID-INPUT (err u502))
(define-constant ERR-ACCESS-DENIED (err u503))
(define-constant ERR-EVENT-NOT-FOUND (err u504))
(define-constant ERR-DUPLICATE-REQUEST (err u505))
(define-constant ERR-INVALID-SEVERITY (err u506))

;; Data variables
(define-data-var contract-owner principal tx-sender)

;; Data maps
(define-map data-sharing-requests
  { request-id: uint }
  {
    requester: principal,
    data-owner: principal,
    request-type: (string-ascii 50), ;; "trial-data", "safety-data", "efficacy-data", "regulatory-data"
    data-identifier: uint, ;; drug-id, trial-id, etc.
    purpose: (string-ascii 300),
    data-fields: (string-ascii 500), ;; comma-separated list of requested fields
    justification: (string-ascii 500),
    request-date: uint,
    status: uint, ;; 1=pending, 2=approved, 3=rejected, 4=expired, 5=revoked
    approval-date: (optional uint),
    expiry-date: (optional uint),
    access-conditions: (optional (string-ascii 500)),
    data-hash: (optional (string-ascii 64)), ;; hash of shared data
    access-count: uint,
    last-accessed: (optional uint)
  }
)

(define-map adverse-events
  { event-id: uint }
  {
    reporter: principal,
    drug-id: uint,
    patient-id: (optional uint),
    event-type: (string-ascii 100),
    severity: uint, ;; 1=mild, 2=moderate, 3=severe, 4=life-threatening, 5=fatal
    onset-date: uint,
    resolution-date: (optional uint),
    outcome: uint, ;; 1=recovered, 2=recovering, 3=not-recovered, 4=fatal, 5=unknown
    causality: uint, ;; 1=unrelated, 2=unlikely, 3=possible, 4=probable, 5=definite
    description: (string-ascii 500),
    concomitant-meds: (string-ascii 300),
    medical-history: (string-ascii 300),
    reporter-type: uint, ;; 1=healthcare-professional, 2=patient, 3=lawyer, 4=other
    country: (string-ascii 50),
    regulatory-reported: bool,
    report-date: uint,
    followup-required: bool,
    data-hash: (string-ascii 64)
  }
)

(define-map safety-signals
  { signal-id: uint }
  {
    drug-id: uint,
    signal-type: (string-ascii 100),
    description: (string-ascii 500),
    detection-method: (string-ascii 100), ;; "statistical", "clinical-review", "literature"
    strength-of-evidence: uint, ;; 1=weak, 2=moderate, 3=strong
    event-count: uint,
    exposure-count: uint,
    reporting-rate: uint, ;; per 100,000 exposures
    detected-date: uint,
    status: uint, ;; 1=under-investigation, 2=confirmed, 3=refuted, 4=inconclusive
    regulatory-action: (optional (string-ascii 200)),
    investigation-summary: (optional (string-ascii 500)),
    detected-by: principal
  }
)

(define-map data-access-logs
  { request-id: uint, access-id: uint }
  {
    accessed-by: principal,
    access-date: uint,
    access-type: (string-ascii 50), ;; "view", "download", "analysis"
    ip-address: (string-ascii 45),
    user-agent: (string-ascii 200),
    data-subset: (optional (string-ascii 200)),
    purpose-stated: (string-ascii 200)
  }
)

(define-map transparency-reports
  { report-id: uint }
  {
    drug-id: uint,
    report-type: (string-ascii 50), ;; "trial-results", "safety-update", "efficacy-summary"
    title: (string-ascii 200),
    summary: (string-ascii 1000),
    publication-date: uint,
    data-cutoff-date: uint,
    report-hash: (string-ascii 64),
    public-access: bool,
    regulatory-submission: bool,
    peer-reviewed: bool,
    published-by: principal
  }
)

(define-map request-counter
  { counter: (string-ascii 10) }
  { value: uint }
)

(define-map event-counter
  { counter: (string-ascii 10) }
  { value: uint }
)

(define-map signal-counter
  { counter: (string-ascii 10) }
  { value: uint }
)

(define-map access-counter
  { request-id: uint }
  { value: uint }
)

(define-map report-counter
  { counter: (string-ascii 10) }
  { value: uint }
)

;; Initialize counters
(map-set request-counter { counter: "requests" } { value: u0 })
(map-set event-counter { counter: "events" } { value: u0 })
(map-set signal-counter { counter: "signals" } { value: u0 })
(map-set report-counter { counter: "reports" } { value: u0 })

;; Private functions
(define-private (is-contract-owner)
  (is-eq tx-sender (var-get contract-owner))
)

(define-private (get-next-request-id)
  (let ((current-count (default-to u0 (get value (map-get? request-counter { counter: "requests" })))))
    (let ((next-id (+ current-count u1)))
      (map-set request-counter { counter: "requests" } { value: next-id })
      next-id
    )
  )
)

(define-private (get-next-event-id)
  (let ((current-count (default-to u0 (get value (map-get? event-counter { counter: "events" })))))
    (let ((next-id (+ current-count u1)))
      (map-set event-counter { counter: "events" } { value: next-id })
      next-id
    )
  )
)

(define-private (get-next-signal-id)
  (let ((current-count (default-to u0 (get value (map-get? signal-counter { counter: "signals" })))))
    (let ((next-id (+ current-count u1)))
      (map-set signal-counter { counter: "signals" } { value: next-id })
      next-id
    )
  )
)

(define-private (get-next-access-id (request-id uint))
  (let ((current-count (default-to u0 (get value (map-get? access-counter { request-id: request-id })))))
    (let ((next-id (+ current-count u1)))
      (map-set access-counter { request-id: request-id } { value: next-id })
      next-id
    )
  )
)

(define-private (get-next-report-id)
  (let ((current-count (default-to u0 (get value (map-get? report-counter { counter: "reports" })))))
    (let ((next-id (+ current-count u1)))
      (map-set report-counter { counter: "reports" } { value: next-id })
      next-id
    )
  )
)

;; Public functions

;; Request data sharing access
(define-public (request-data-access
  (data-owner principal)
  (request-type (string-ascii 50))
  (data-identifier uint)
  (purpose (string-ascii 300))
  (data-fields (string-ascii 500))
  (justification (string-ascii 500))
)
  (let ((request-id (get-next-request-id)))
    (begin
      (asserts! (not (is-eq tx-sender data-owner)) ERR-INVALID-INPUT)
      (asserts! (> (len request-type) u0) ERR-INVALID-INPUT)
      (asserts! (> (len purpose) u0) ERR-INVALID-INPUT)
      (asserts! (> (len justification) u0) ERR-INVALID-INPUT)

      (map-set data-sharing-requests
        { request-id: request-id }
        {
          requester: tx-sender,
          data-owner: data-owner,
          request-type: request-type,
          data-identifier: data-identifier,
          purpose: purpose,
          data-fields: data-fields,
          justification: justification,
          request-date: block-height,
          status: u1, ;; pending
          approval-date: none,
          expiry-date: none,
          access-conditions: none,
          data-hash: none,
          access-count: u0,
          last-accessed: none
        }
      )

      ;; Initialize access counter
      (map-set access-counter { request-id: request-id } { value: u0 })

      (ok request-id)
    )
  )
)

;; Approve or reject data sharing request
(define-public (respond-to-data-request
  (request-id uint)
  (approve bool)
  (access-conditions (optional (string-ascii 500)))
  (expiry-blocks uint)
  (data-hash (optional (string-ascii 64)))
)
  (let ((request (map-get? data-sharing-requests { request-id: request-id })))
    (begin
      (asserts! (is-some request) ERR-DATA-REQUEST-NOT-FOUND)
      (asserts! (is-eq tx-sender (get data-owner (unwrap-panic request))) ERR-NOT-AUTHORIZED)
      (asserts! (is-eq (get status (unwrap-panic request)) u1) ERR-INVALID-INPUT) ;; must be pending

      (map-set data-sharing-requests
        { request-id: request-id }
        (merge (unwrap-panic request) {
          status: (if approve u2 u3), ;; approved or rejected
          approval-date: (some block-height),
          expiry-date: (if approve (some (+ block-height expiry-blocks)) none),
          access-conditions: access-conditions,
          data-hash: data-hash
        })
      )
      (ok true)
    )
  )
)

;; Log data access
(define-public (log-data-access
  (request-id uint)
  (access-type (string-ascii 50))
  (ip-address (string-ascii 45))
  (user-agent (string-ascii 200))
  (purpose-stated (string-ascii 200))
)
  (let ((request (map-get? data-sharing-requests { request-id: request-id }))
        (access-id (get-next-access-id request-id)))
    (begin
      (asserts! (is-some request) ERR-DATA-REQUEST-NOT-FOUND)
      (asserts! (is-eq tx-sender (get requester (unwrap-panic request))) ERR-NOT-AUTHORIZED)
      (asserts! (is-eq (get status (unwrap-panic request)) u2) ERR-ACCESS-DENIED) ;; must be approved

      ;; Check if access has expired
      (asserts! (match (get expiry-date (unwrap-panic request))
        expiry (< block-height expiry)
        true) ERR-ACCESS-DENIED)

      (map-set data-access-logs
        { request-id: request-id, access-id: access-id }
        {
          accessed-by: tx-sender,
          access-date: block-height,
          access-type: access-type,
          ip-address: ip-address,
          user-agent: user-agent,
          data-subset: none,
          purpose-stated: purpose-stated
        }
      )

      ;; Update access count and last accessed
      (map-set data-sharing-requests
        { request-id: request-id }
        (merge (unwrap-panic request) {
          access-count: (+ (get access-count (unwrap-panic request)) u1),
          last-accessed: (some block-height)
        })
      )

      (ok access-id)
    )
  )
)

;; Report adverse event
(define-public (report-adverse-event
  (drug-id uint)
  (patient-id (optional uint))
  (event-type (string-ascii 100))
  (severity uint)
  (onset-date uint)
  (outcome uint)
  (causality uint)
  (description (string-ascii 500))
  (concomitant-meds (string-ascii 300))
  (medical-history (string-ascii 300))
  (reporter-type uint)
  (country (string-ascii 50))
  (data-hash (string-ascii 64))
)
  (let ((event-id (get-next-event-id)))
    (begin
      (asserts! (and (>= severity u1) (<= severity u5)) ERR-INVALID-SEVERITY)
      (asserts! (and (>= outcome u1) (<= outcome u5)) ERR-INVALID-INPUT)
      (asserts! (and (>= causality u1) (<= causality u5)) ERR-INVALID-INPUT)
      (asserts! (and (>= reporter-type u1) (<= reporter-type u4)) ERR-INVALID-INPUT)
      (asserts! (> (len event-type) u0) ERR-INVALID-INPUT)
      (asserts! (> (len description) u0) ERR-INVALID-INPUT)
      (asserts! (> (len data-hash) u0) ERR-INVALID-INPUT)

      (map-set adverse-events
        { event-id: event-id }
        {
          reporter: tx-sender,
          drug-id: drug-id,
          patient-id: patient-id,
          event-type: event-type,
          severity: severity,
          onset-date: onset-date,
          resolution-date: none,
          outcome: outcome,
          causality: causality,
          description: description,
          concomitant-meds: concomitant-meds,
          medical-history: medical-history,
          reporter-type: reporter-type,
          country: country,
          regulatory-reported: false,
          report-date: block-height,
          followup-required: (>= severity u3), ;; severe events need followup
          data-hash: data-hash
        }
      )
      (ok event-id)
    )
  )
)

;; Create safety signal
(define-public (create-safety-signal
  (drug-id uint)
  (signal-type (string-ascii 100))
  (description (string-ascii 500))
  (detection-method (string-ascii 100))
  (strength-of-evidence uint)
  (event-count uint)
  (exposure-count uint)
)
  (let ((signal-id (get-next-signal-id)))
    (begin
      (asserts! (> (len signal-type) u0) ERR-INVALID-INPUT)
      (asserts! (> (len description) u0) ERR-INVALID-INPUT)
      (asserts! (and (>= strength-of-evidence u1) (<= strength-of-evidence u3)) ERR-INVALID-INPUT)
      (asserts! (> event-count u0) ERR-INVALID-INPUT)
      (asserts! (> exposure-count u0) ERR-INVALID-INPUT)

      (let ((reporting-rate (/ (* event-count u100000) exposure-count)))
        (map-set safety-signals
          { signal-id: signal-id }
          {
            drug-id: drug-id,
            signal-type: signal-type,
            description: description,
            detection-method: detection-method,
            strength-of-evidence: strength-of-evidence,
            event-count: event-count,
            exposure-count: exposure-count,
            reporting-rate: reporting-rate,
            detected-date: block-height,
            status: u1, ;; under-investigation
            regulatory-action: none,
            investigation-summary: none,
            detected-by: tx-sender
          }
        )
      )
      (ok signal-id)
    )
  )
)

;; Publish transparency report
(define-public (publish-transparency-report
  (drug-id uint)
  (report-type (string-ascii 50))
  (title (string-ascii 200))
  (summary (string-ascii 1000))
  (data-cutoff-date uint)
  (report-hash (string-ascii 64))
  (public-access bool)
  (regulatory-submission bool)
)
  (let ((report-id (get-next-report-id)))
    (begin
      (asserts! (> (len report-type) u0) ERR-INVALID-INPUT)
      (asserts! (> (len title) u0) ERR-INVALID-INPUT)
      (asserts! (> (len summary) u0) ERR-INVALID-INPUT)
      (asserts! (> (len report-hash) u0) ERR-INVALID-INPUT)
      (asserts! (< data-cutoff-date block-height) ERR-INVALID-INPUT)

      (map-set transparency-reports
        { report-id: report-id }
        {
          drug-id: drug-id,
          report-type: report-type,
          title: title,
          summary: summary,
          publication-date: block-height,
          data-cutoff-date: data-cutoff-date,
          report-hash: report-hash,
          public-access: public-access,
          regulatory-submission: regulatory-submission,
          peer-reviewed: false,
          published-by: tx-sender
        }
      )
      (ok report-id)
    )
  )
)

;; Read-only functions

;; Get data sharing request
(define-read-only (get-data-request (request-id uint))
  (map-get? data-sharing-requests { request-id: request-id })
)

;; Get adverse event
(define-read-only (get-adverse-event (event-id uint))
  (map-get? adverse-events { event-id: event-id })
)

;; Get safety signal
(define-read-only (get-safety-signal (signal-id uint))
  (map-get? safety-signals { signal-id: signal-id })
)

;; Get access log
(define-read-only (get-access-log (request-id uint) (access-id uint))
  (map-get? data-access-logs { request-id: request-id, access-id: access-id })
)

;; Get transparency report
(define-read-only (get-transparency-report (report-id uint))
  (map-get? transparency-reports { report-id: report-id })
)

;; Get request count
(define-read-only (get-request-count)
  (default-to u0 (get value (map-get? request-counter { counter: "requests" })))
)

;; Get adverse event count
(define-read-only (get-event-count)
  (default-to u0 (get value (map-get? event-counter { counter: "events" })))
)

;; Get safety signal count
(define-read-only (get-signal-count)
  (default-to u0 (get value (map-get? signal-counter { counter: "signals" })))
)

;; Check if data access is valid
(define-read-only (is-access-valid (request-id uint))
  (match (map-get? data-sharing-requests { request-id: request-id })
    request (and
      (is-eq (get status request) u2) ;; approved
      (match (get expiry-date request)
        expiry (< block-height expiry)
        true))
    false
  )
)

;; Get contract owner
(define-read-only (get-contract-owner)
  (var-get contract-owner)
)
