//
//  PermissionManager.swift
//  BooksAudioRecorder
//
//  Handles macOS permission requests and status checking
//

import Foundation
import ScreenCaptureKit
import AppKit

/// Represents the current status of a permission
enum PermissionStatus: Equatable {
    case unknown
    case granted
    case denied
    case restricted
}

/// Protocol defining permission management capabilities
protocol PermissionManagerProtocol {
    func checkScreenCapturePermission() async -> Bool
    func checkAccessibilityPermission() -> Bool
    func requestScreenCapturePermission() async
    func openSystemPreferences(for permission: PermissionType)
}

/// Manages macOS permission requests and status checking
@MainActor
class PermissionManager: PermissionManagerProtocol {
    
    // MARK: - Permission Checking
    
    /// Checks if Screen Recording permission is granted using SCShareableContent
    /// - Returns: true if permission is granted, false otherwise
    func checkScreenCapturePermission() async -> Bool {
        do {
            // Attempting to get shareable content will succeed only if permission is granted
            _ = try await SCShareableContent.current
            return true
        } catch {
            return false
        }
    }
    
    /// Checks if Accessibility permission is granted using AXIsProcessTrusted
    /// - Returns: true if permission is granted, false otherwise
    func checkAccessibilityPermission() -> Bool {
        return AXIsProcessTrusted()
    }

    
    /// Checks all required permissions and returns the overall status
    /// - Returns: PermissionStatus indicating the combined permission state
    func checkAllPermissions() async -> PermissionStatus {
        let screenCaptureGranted = await checkScreenCapturePermission()
        let accessibilityGranted = checkAccessibilityPermission()
        
        if screenCaptureGranted && accessibilityGranted {
            return .granted
        } else {
            return .denied
        }
    }
    
    /// Returns detailed status for each permission type
    /// - Returns: Dictionary mapping PermissionType to its current status
    func getDetailedPermissionStatus() async -> [PermissionType: PermissionStatus] {
        let screenCaptureGranted = await checkScreenCapturePermission()
        let accessibilityGranted = checkAccessibilityPermission()
        
        return [
            .screenRecording: screenCaptureGranted ? .granted : .denied,
            .accessibility: accessibilityGranted ? .granted : .denied
        ]
    }
    
    // MARK: - Permission Requests
    
    /// Triggers the system prompt for Screen Recording permission
    /// Note: On macOS, this is done by attempting to access SCShareableContent
    func requestScreenCapturePermission() async {
        // Attempting to access shareable content triggers the permission prompt
        // if permission hasn't been requested before
        do {
            _ = try await SCShareableContent.current
        } catch {
            // Permission denied or prompt shown - this is expected
        }
    }
    
    /// Requests Accessibility permission by prompting the user
    /// - Parameter prompt: If true, shows a system dialog prompting the user
    func requestAccessibilityPermission(prompt: Bool = true) {
        let options: NSDictionary = [kAXTrustedCheckOptionPrompt.takeUnretainedValue(): prompt]
        AXIsProcessTrustedWithOptions(options)
    }
    
    // MARK: - System Settings Navigation
    
    /// Opens System Settings to the appropriate pane for the given permission type
    /// - Parameter permission: The type of permission to open settings for
    func openSystemPreferences(for permission: PermissionType) {
        let urlString: String
        
        switch permission {
        case .screenRecording:
            // Opens Privacy & Security > Screen Recording
            urlString = "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture"
        case .accessibility:
            // Opens Privacy & Security > Accessibility
            urlString = "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"
        }
        
        if let url = URL(string: urlString) {
            NSWorkspace.shared.open(url)
        }
    }
    
    /// Opens System Settings to the Privacy & Security pane
    func openPrivacySettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security") {
            NSWorkspace.shared.open(url)
        }
    }
}
