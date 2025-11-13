//
//  NFCReader.swift
//  Attendance
//
//  Created by Yanis Zeghiche on 12/11/2025.
//

import Foundation
import CoreNFC
import Combine

let NFCReaderErrorDomain = "com.example.NFCReaderError"

class NFCReader: NSObject, ObservableObject, NFCNDEFReaderSessionDelegate {
    @Published var lastTag: String?
    
    private var onTagRead: ((String) -> Void)?
    private var onError: ((Error) -> Void)?
    private var onSessionEnded: (() -> Void)?
    private var session: NFCNDEFReaderSession?
    
    func startReading(onTagRead: @escaping (String) -> Void,
                     onError: ((Error) -> Void)? = nil,
                     onSessionEnded: (() -> Void)? = nil) {
        self.onTagRead = onTagRead
        self.onError = onError
        self.onSessionEnded = onSessionEnded
        
        #if targetEnvironment(simulator)
        // Simulator does not support NFC; report a clear error.
        let err = NSError(domain: NFCReaderErrorDomain,
                          code: -2,
                          userInfo: [NSLocalizedDescriptionKey: "NFC is not available in the simulator. Please run on an iPhone device."])
        onError?(err)
        return
        #else
        guard NFCNDEFReaderSession.readingAvailable else {
            onError?(NSError(domain: NFCReaderErrorDomain, code: -1, userInfo: [NSLocalizedDescriptionKey: "NFC not available on this device"]))
            return
        }
        
        session = NFCNDEFReaderSession(delegate: self, queue: .main, invalidateAfterFirstRead: true)
        session?.alertMessage = "Bring your iPhone close to the NFC tag."
        session?.begin()
        #endif
    }
    
    // Handle session invalidation
    func readerSession(_ session: NFCNDEFReaderSession, didInvalidateWithError error: Error) {
        let ns = error as NSError
        
        // Ignore the normal "First NDEF tag read" or code 100 indicating expected invalidation
        if ns.code == 100 || error.localizedDescription.contains("First NDEF tag read") {
            DispatchQueue.main.async { [weak self] in
                self?.onSessionEnded?()
                self?.onSessionEnded = nil
            }
            return
        }
        
        // Report real errors via onError
        DispatchQueue.main.async {
            self.onError?(error)
        }
    }
    
    // Effective tag reading
    func readerSession(_ session: NFCNDEFReaderSession, didDetectNDEFs messages: [NFCNDEFMessage]) {
        guard let record = messages.first?.records.first else {
            DispatchQueue.main.async { self.onTagRead?("UNKNOWN_TAG") }
            return
        }
        
        let payload = record.payload
        guard payload.count > 1 else {
            DispatchQueue.main.async { self.onTagRead?("UNKNOWN_TAG") }
            return
        }
        
        let status = payload[0]
        let langCodeLen = Int(status & 0x3F)
        let textStart = 1 + langCodeLen
        
        let text = String(data: payload.subdata(in: textStart..<payload.count), encoding: .utf8) ?? "UNKNOWN_TAG"
        
        print("TAG READ: \(text)")
        
        DispatchQueue.main.async {
            self.lastTag = text
            self.onTagRead?(text)
        }
    }
}

