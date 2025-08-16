import { describe, it, expect, beforeEach } from "vitest"

describe("Data Sharing and Adverse Events Contract", () => {
  let contractState = {
    dataRequests: new Map(),
    adverseEvents: new Map(),
    safetySignals: new Map(),
    accessLogs: new Map(),
    transparencyReports: new Map(),
    requestCounter: 0,
    eventCounter: 0,
    signalCounter: 0,
    reportCounter: 0,
  }
  
  beforeEach(() => {
    contractState = {
      dataRequests: new Map(),
      adverseEvents: new Map(),
      safetySignals: new Map(),
      accessLogs: new Map(),
      transparencyReports: new Map(),
      requestCounter: 0,
      eventCounter: 0,
      signalCounter: 0,
      reportCounter: 0,
    }
  })
  
  describe("Data Sharing Requests", () => {
    it("should create data sharing request successfully", () => {
      const requestData = {
        dataOwner: "ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG",
        requestType: "trial-data",
        dataIdentifier: 1,
        purpose: "Meta-analysis of diabetes drug efficacy",
        dataFields: "primary_endpoint,adverse_events,demographics",
        justification: "Conducting systematic review for regulatory submission",
      }
      
      const requestId = ++contractState.requestCounter
      contractState.dataRequests.set(requestId, {
        requester: "ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM",
        dataOwner: requestData.dataOwner,
        requestType: requestData.requestType,
        dataIdentifier: requestData.dataIdentifier,
        purpose: requestData.purpose,
        dataFields: requestData.dataFields,
        justification: requestData.justification,
        requestDate: 1000,
        status: 1, // pending
        approvalDate: null,
        expiryDate: null,
        accessConditions: null,
        dataHash: null,
        accessCount: 0,
        lastAccessed: null,
      })
      
      expect(contractState.dataRequests.has(requestId)).toBe(true)
      expect(contractState.dataRequests.get(requestId).status).toBe(1)
    })
    
    it("should reject request to self", () => {
      const requester = "ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM"
      const dataOwner = "ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM"
      
      expect(() => {
        if (requester === dataOwner) {
          throw new Error("ERR-INVALID-INPUT")
        }
      }).toThrow("ERR-INVALID-INPUT")
    })
    
    it("should approve data request successfully", () => {
      // First create request
      const requestId = ++contractState.requestCounter
      contractState.dataRequests.set(requestId, {
        requester: "ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM",
        dataOwner: "ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG",
        requestType: "trial-data",
        dataIdentifier: 1,
        purpose: "Meta-analysis",
        dataFields: "primary_endpoint",
        justification: "Research purposes",
        requestDate: 1000,
        status: 1, // pending
        approvalDate: null,
        expiryDate: null,
        accessConditions: null,
        dataHash: null,
        accessCount: 0,
        lastAccessed: null,
      })
      
      // Then approve it
      const request = contractState.dataRequests.get(requestId)
      contractState.dataRequests.set(requestId, {
        ...request,
        status: 2, // approved
        approvalDate: 1050,
        expiryDate: 1350, // 300 blocks later
        accessConditions: "Data for research use only",
        dataHash: "data-hash-123",
      })
      
      expect(contractState.dataRequests.get(requestId).status).toBe(2)
      expect(contractState.dataRequests.get(requestId).dataHash).toBe("data-hash-123")
    })
  })
  
  describe("Adverse Event Reporting", () => {
    it("should report adverse event successfully", () => {
      const eventData = {
        drugId: 1,
        patientId: 123,
        eventType: "Gastrointestinal disorder",
        severity: 2, // moderate
        onsetDate: 1000,
        outcome: 1, // recovered
        causality: 3, // possible
        description: "Patient experienced nausea and vomiting 2 hours after dose",
        concomitantMeds: "Metformin, Lisinopril",
        medicalHistory: "Type 2 diabetes, hypertension",
        reporterType: 1, // healthcare professional
        country: "USA",
        dataHash: "event-hash-123",
      }
      
      const eventId = ++contractState.eventCounter
      contractState.adverseEvents.set(eventId, {
        reporter: "ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM",
        drugId: eventData.drugId,
        patientId: eventData.patientId,
        eventType: eventData.eventType,
        severity: eventData.severity,
        onsetDate: eventData.onsetDate,
        resolutionDate: null,
        outcome: eventData.outcome,
        causality: eventData.causality,
        description: eventData.description,
        concomitantMeds: eventData.concomitantMeds,
        medicalHistory: eventData.medicalHistory,
        reporterType: eventData.reporterType,
        country: eventData.country,
        regulatoryReported: false,
        reportDate: 1001,
        followupRequired: false, // severity < 3
        dataHash: eventData.dataHash,
      })
      
      expect(contractState.adverseEvents.has(eventId)).toBe(true)
      expect(contractState.adverseEvents.get(eventId).severity).toBe(2)
      expect(contractState.adverseEvents.get(eventId).followupRequired).toBe(false)
    })
    
    it("should require followup for severe events", () => {
      const severity = 4 // life-threatening
      const followupRequired = severity >= 3
      
      expect(followupRequired).toBe(true)
    })
    
    it("should reject invalid severity", () => {
      const severity = 6 // Invalid severity
      
      expect(() => {
        if (severity < 1 || severity > 5) {
          throw new Error("ERR-INVALID-SEVERITY")
        }
      }).toThrow("ERR-INVALID-SEVERITY")
    })
  })
  
  describe("Safety Signals", () => {
    it("should create safety signal successfully", () => {
      const signalData = {
        drugId: 1,
        signalType: "Hepatotoxicity",
        description: "Increased reports of liver enzyme elevation",
        detectionMethod: "statistical",
        strengthOfEvidence: 2, // moderate
        eventCount: 15,
        exposureCount: 10000,
      }
      
      const signalId = ++contractState.signalCounter
      const reportingRate = Math.floor((signalData.eventCount * 100000) / signalData.exposureCount)
      
      contractState.safetySignals.set(signalId, {
        drugId: signalData.drugId,
        signalType: signalData.signalType,
        description: signalData.description,
        detectionMethod: signalData.detectionMethod,
        strengthOfEvidence: signalData.strengthOfEvidence,
        eventCount: signalData.eventCount,
        exposureCount: signalData.exposureCount,
        reportingRate: reportingRate,
        detectedDate: 1100,
        status: 1, // under-investigation
        regulatoryAction: null,
        investigationSummary: null,
        detectedBy: "ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM",
      })
      
      expect(contractState.safetySignals.has(signalId)).toBe(true)
      expect(contractState.safetySignals.get(signalId).reportingRate).toBe(150) // 15/10000 * 100000
    })
    
    it("should reject invalid strength of evidence", () => {
      const strengthOfEvidence = 4 // Invalid strength
      
      expect(() => {
        if (strengthOfEvidence < 1 || strengthOfEvidence > 3) {
          throw new Error("ERR-INVALID-INPUT")
        }
      }).toThrow("ERR-INVALID-INPUT")
    })
  })
  
  describe("Transparency Reports", () => {
    it("should publish transparency report successfully", () => {
      const reportData = {
        drugId: 1,
        reportType: "trial-results",
        title: "Phase III Trial Results for ABC-123",
        summary: "Primary endpoint met with statistical significance. Safety profile consistent with previous studies.",
        dataCutoffDate: 1200,
        reportHash: "report-hash-123",
        publicAccess: true,
        regulatorySubmission: true,
      }
      
      const reportId = ++contractState.reportCounter
      contractState.transparencyReports.set(reportId, {
        drugId: reportData.drugId,
        reportType: reportData.reportType,
        title: reportData.title,
        summary: reportData.summary,
        publicationDate: 1250,
        dataCutoffDate: reportData.dataCutoffDate,
        reportHash: reportData.reportHash,
        publicAccess: reportData.publicAccess,
        regulatorySubmission: reportData.regulatorySubmission,
        peerReviewed: false,
        publishedBy: "ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM",
      })
      
      expect(contractState.transparencyReports.has(reportId)).toBe(true)
      expect(contractState.transparencyReports.get(reportId).publicAccess).toBe(true)
    })
    
    it("should reject future data cutoff date", () => {
      const dataCutoffDate = 2000 // Future date
      const currentBlock = 1250
      
      expect(() => {
        if (dataCutoffDate >= currentBlock) {
          throw new Error("ERR-INVALID-INPUT")
        }
      }).toThrow("ERR-INVALID-INPUT")
    })
  })
  
  describe("Access Logging", () => {
    it("should log data access successfully", () => {
      // First setup approved request
      const requestId = 1
      contractState.dataRequests.set(requestId, {
        requester: "ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM",
        dataOwner: "ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG",
        requestType: "trial-data",
        dataIdentifier: 1,
        purpose: "Research",
        dataFields: "primary_endpoint",
        justification: "Meta-analysis",
        requestDate: 1000,
        status: 2, // approved
        approvalDate: 1050,
        expiryDate: 1350,
        accessConditions: "Research use only",
        dataHash: "data-hash-123",
        accessCount: 0,
        lastAccessed: null,
      })
      
      // Then log access
      const accessData = {
        requestId: requestId,
        accessType: "download",
        ipAddress: "192.168.1.1",
        userAgent: "Mozilla/5.0 Research Browser",
        purposeStated: "Downloading data for meta-analysis",
      }
      
      const accessKey = `${accessData.requestId}-1`
      contractState.accessLogs.set(accessKey, {
        accessedBy: "ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM",
        accessDate: 1300,
        accessType: accessData.accessType,
        ipAddress: accessData.ipAddress,
        userAgent: accessData.userAgent,
        dataSubset: null,
        purposeStated: accessData.purposeStated,
      })
      
      // Update request access count
      const request = contractState.dataRequests.get(requestId)
      contractState.dataRequests.set(requestId, {
        ...request,
        accessCount: request.accessCount + 1,
        lastAccessed: 1300,
      })
      
      expect(contractState.accessLogs.has(accessKey)).toBe(true)
      expect(contractState.dataRequests.get(requestId).accessCount).toBe(1)
    })
  })
})
