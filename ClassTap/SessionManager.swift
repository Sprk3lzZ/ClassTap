//
//  SessionManager.swift
//  Attendance
//
//  Created by Yanis Zeghiche on 12/11/2025.
//

import SwiftUI
import Combine

class SessionManager: ObservableObject {
    @Published var authToken: String? {
        didSet {
            if let token = authToken {
                UserDefaults.standard.set(token, forKey: "authToken")
            } else {
                UserDefaults.standard.removeObject(forKey: "authToken")
            }
        }
    }
    
    init() {
        self.authToken = UserDefaults.standard.string(forKey: "authToken")
    }
    
    var isLoggedIn: Bool {
        return authToken != nil
    }
}
