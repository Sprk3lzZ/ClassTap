//
//  CheckinView.swift
//  Attendance
//
//  Created by Yanis Zeghiche on 12/11/2025.
//

import SwiftUI

struct CheckinView: View {
    @EnvironmentObject var session: SessionManager
    @State private var statusMessage: String = "Tap the button below to scan your NFC tag"
    @State private var isLoading = false
    @State private var showSuccessAnimation = false
    @State private var successScale: CGFloat = 0.5
    @State private var successOpacity: Double = 0.0
    @State private var nfcSessionClosed = false
    @State private var shouldTriggerAnimationAfterSession = false
    
    private let nfcReader = NFCReader()
    let backendURL = URL(string: "https://isys556-attendance-production.up.railway.app")!
    
    var body: some View {
        ZStack {
            // Beautiful gradient background
            LinearGradient(
                gradient: Gradient(colors: [
                    Color(red: 0.1, green: 0.2, blue: 0.6),
                    Color(red: 0.3, green: 0.1, blue: 0.7),
                    Color(red: 0.5, green: 0.2, blue: 0.8)
                ]),
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()
            
            VStack(spacing: 40) {
                // Greeting section at the top
                VStack(spacing: 8) {
                    if let firstName = session.firstName, let lastName = session.lastName {
                        Text("Hi \(firstName) \(lastName)")
                            .font(.system(size: 24, weight: .semibold, design: .rounded))
                            .foregroundColor(.white)
                            .shadow(color: .black.opacity(0.2), radius: 5, x: 0, y: 2)
                            .padding(.top, 20)
                    } else if let firstName = session.firstName {
                        Text("Hi \(firstName)")
                            .font(.system(size: 24, weight: .semibold, design: .rounded))
                            .foregroundColor(.white)
                            .shadow(color: .black.opacity(0.2), radius: 5, x: 0, y: 2)
                            .padding(.top, 20)
                    }
                }
                
                Spacer()
                
                // Title section
                VStack(spacing: 12) {
                    Text("Attendance")
                        .font(.system(size: 48, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                        .shadow(color: .black.opacity(0.2), radius: 5, x: 0, y: 2)
                    
                    Text(statusMessage)
                        .font(.system(size: 18, weight: .medium))
                        .foregroundColor(.white.opacity(0.9))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 40)
                        .padding(.top, 8)
                }
                
                Spacer()
                
                // Large round scan button
                ZStack {
                    Button {
                        startScan()
                    } label: {
                        ZStack {
                            Circle()
                                .fill(
                                    LinearGradient(
                                        gradient: Gradient(colors: [
                                            Color.white,
                                            Color.white.opacity(0.95)
                                        ]),
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                                .frame(width: 200, height: 200)
                                .shadow(color: .black.opacity(0.3), radius: 20, x: 0, y: 10)
                            
                            if isLoading {
                                ProgressView()
                                    .progressViewStyle(CircularProgressViewStyle(tint: Color(red: 0.2, green: 0.3, blue: 0.8)))
                                    .scaleEffect(1.5)
                            } else {
                                VStack(spacing: 12) {
                                    Image(systemName: "waveform.circle.fill")
                                        .font(.system(size: 50))
                                        .foregroundColor(Color(red: 0.2, green: 0.3, blue: 0.8))
                                    
                                    Text("SCAN")
                                        .font(.system(size: 32, weight: .bold, design: .rounded))
                                        .foregroundColor(Color(red: 0.2, green: 0.3, blue: 0.8))
                                    
                                    Text("CHECKIN")
                                        .font(.system(size: 24, weight: .semibold, design: .rounded))
                                        .foregroundColor(Color(red: 0.2, green: 0.3, blue: 0.8))
                                }
                            }
                        }
                    }
                    .disabled(isLoading)
                    .scaleEffect(isLoading ? 0.95 : 1.0)
                    .animation(.easeInOut(duration: 0.2), value: isLoading)
                    
                    // Success animation overlay
                    if showSuccessAnimation {
                        ZStack {
                            // Expanding circles
                            ForEach(0..<3) { index in
                                Circle()
                                    .stroke(Color.green.opacity(0.6), lineWidth: 3)
                                    .frame(width: 200 + CGFloat(index * 50), height: 200 + CGFloat(index * 50))
                                    .scaleEffect(successScale)
                                    .opacity(successOpacity - Double(index) * 0.2)
                            }
                            
                            // Checkmark icon
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 80))
                                .foregroundColor(.green)
                                .scaleEffect(successScale)
                                .opacity(successOpacity)
                        }
                    }
                }
                
                Spacer()
                
                // Status indicator
                if statusMessage.contains("✅") || statusMessage.contains("Success") {
                    HStack(spacing: 8) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 24))
                            .foregroundColor(.green)
                        Text(statusMessage)
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(.white)
                    }
                    .padding()
                    .background(Color.white.opacity(0.2))
                    .cornerRadius(16)
                    .padding(.horizontal, 40)
                } else if statusMessage.contains("Error") || statusMessage.contains("Erreur") || statusMessage.contains("NFC") {
                    HStack(spacing: 8) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.system(size: 24))
                            .foregroundColor(.red)
                        Text(statusMessage)
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(.white)
                    }
                    .padding()
                    .background(Color.white.opacity(0.2))
                    .cornerRadius(16)
                    .padding(.horizontal, 40)
                }
                
                Spacer()
            }
            .padding(.vertical, 40)
            .onAppear {
                // Fetch user info if not already loaded
                if (session.firstName == nil || session.lastName == nil) && session.authToken != nil {
                    fetchUserInfo()
                }
            }
        }
    }
    
    func startScan() {
        statusMessage = "Bring your iPhone close to the NFC tag..."
        nfcSessionClosed = false
        shouldTriggerAnimationAfterSession = false
        
        nfcReader.startReading(
            onTagRead: { tagId in
                // Filter out synthetic error strings just in case
                if tagId.hasPrefix("NFC_ERROR:") {
                    DispatchQueue.main.async {
                        self.statusMessage = "NFC Error: \(tagId.replacingOccurrences(of: "NFC_ERROR:", with: ""))"
                    }
                } else {
                    checkin(tagId: tagId)
                }
            },
            onError: { error in
                DispatchQueue.main.async {
                    self.statusMessage = "NFC Error: \(error.localizedDescription)"
                    self.nfcSessionClosed = true
                    self.shouldTriggerAnimationAfterSession = false
                }
            },
            onSessionEnded: {
                self.nfcSessionClosed = true
                if self.shouldTriggerAnimationAfterSession {
                    self.shouldTriggerAnimationAfterSession = false
                    self.triggerSuccessAnimation()
                }
            }
        )
    }
    
    func checkin(tagId: String) {
        guard let token = session.authToken else {
            statusMessage = "Error: Not logged in. Please reinstall the app."
            return
        }
        
        isLoading = true
        
        // Avoid leading slash to prevent double slashes
        let url = backendURL.appendingPathComponent("checkin")
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        
        let body: [String: String] = [
            "tagId": tagId
        ]
        
        request.addValue("application/json", forHTTPHeaderField: "Content-Type")
        request.addValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.httpBody = try? JSONSerialization.data(withJSONObject: body)
        
        URLSession.shared.dataTask(with: request) { data, response, error in
            DispatchQueue.main.async { self.isLoading = false }
            
            if let error = error {
                DispatchQueue.main.async {
                    self.statusMessage = "Network error: \(error.localizedDescription)"
                    self.shouldTriggerAnimationAfterSession = false
                }
                return
            }
            
            guard let httpResp = response as? HTTPURLResponse else {
                DispatchQueue.main.async {
                    self.statusMessage = "Invalid server response"
                    self.shouldTriggerAnimationAfterSession = false
                }
                return
            }
            
            if httpResp.statusCode == 200 {
                DispatchQueue.main.async {
                    self.statusMessage = "Attendance recorded successfully ✅"
                    if self.nfcSessionClosed {
                        self.triggerSuccessAnimation()
                    } else {
                        self.shouldTriggerAnimationAfterSession = true
                    }
                }
            } else if httpResp.statusCode == 409 {
                DispatchQueue.main.async {
                    self.statusMessage = "Already checked in for today ✅"
                    if self.nfcSessionClosed {
                        self.triggerSuccessAnimation()
                    } else {
                        self.shouldTriggerAnimationAfterSession = true
                    }
                }
            } else {
                DispatchQueue.main.async {
                    self.statusMessage = "Error (\(httpResp.statusCode)) during check-in"
                    self.shouldTriggerAnimationAfterSession = false
                }
            }
        }.resume()
    }
    
    func triggerSuccessAnimation() {
        showSuccessAnimation = true
        successScale = 0.5
        successOpacity = 0.0
        
        // Animate scale and opacity
        withAnimation(.spring(response: 0.6, dampingFraction: 0.6)) {
            successScale = 1.2
            successOpacity = 1.0
        }
        
        // Then fade out
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
            withAnimation(.easeOut(duration: 0.3)) {
                successScale = 1.5
                successOpacity = 0.0
            }
            
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                showSuccessAnimation = false
            }
        }
    }
    
    func fetchUserInfo() {
        guard let token = session.authToken else { return }
        
        let url = backendURL.appendingPathComponent("me")
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.addValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        
        URLSession.shared.dataTask(with: request) { data, response, error in
            guard let data = data,
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
                return
            }
            
            DispatchQueue.main.async {
                if let firstName = json["firstName"] as? String {
                    self.session.firstName = firstName
                }
                if let lastName = json["lastName"] as? String {
                    self.session.lastName = lastName
                }
            }
        }.resume()
    }
}

