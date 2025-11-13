//
//  AttendanceApp.swift
//  Attendance
//
//  Created by Yanis Zeghiche on 12/11/2025.
//

import SwiftUI

@main
struct TapClass: App {
    @StateObject private var session = SessionManager()

    var body: some Scene {
        WindowGroup {
            if session.isLoggedIn {
                CheckinView()
                    .environmentObject(session)
            } else {
                LoginView()
                    .environmentObject(session)
            }
        }
    }
}
