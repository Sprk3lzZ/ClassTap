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
                // Clear cached user info on logout
                firstName = nil
                lastName = nil
            }
        }
    }
    
    @Published var firstName: String? {
        didSet {
            if let value = firstName {
                UserDefaults.standard.set(value, forKey: "firstName")
            } else {
                UserDefaults.standard.removeObject(forKey: "firstName")
            }
        }
    }
    
    @Published var lastName: String? {
        didSet {
            if let value = lastName {
                UserDefaults.standard.set(value, forKey: "lastName")
            } else {
                UserDefaults.standard.removeObject(forKey: "lastName")
            }
        }
    }
    
    init() {
        self.authToken = UserDefaults.standard.string(forKey: "authToken")
        self.firstName = UserDefaults.standard.string(forKey: "firstName")
        self.lastName = UserDefaults.standard.string(forKey: "lastName")
    }
    
    var isLoggedIn: Bool {
        return authToken != nil
    }
}

