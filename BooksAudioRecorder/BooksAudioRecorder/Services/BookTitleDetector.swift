//
//  BookTitleDetector.swift
//  BooksAudioRecorder
//
//  Detects the currently open book in the Books app using AppleScript.
//

import Foundation
import AppKit

/// Protocol defining book title detection capabilities
protocol BookTitleDetectorProtocol {
    func detectCurrentBookTitle() async -> String?
    func isBooksAppRunning() -> Bool
}

/// Detects the currently open book in the Books app using AppleScript
class BookTitleDetector: BookTitleDetectorProtocol {
    
    // MARK: - Book Title Detection
    
    /// Detects the currently open book title from the Books app using AppleScript
    /// - Returns: The book title if detected, nil otherwise
    func detectCurrentBookTitle() async -> String? {
        // First check if Books app is running
        guard isBooksAppRunning() else {
            return nil
        }
        
        // AppleScript to query Books app for the current book title
        let scriptSource = """
        tell application "Books"
            try
                set currentBook to name of front window
                if currentBook is not missing value then
                    return currentBook
                end if
            end try
        end tell
        return ""
        """
        
        return await executeAppleScript(scriptSource)
    }
    
    // MARK: - Books App Status
    
    /// Checks if the Books app is currently running
    /// - Returns: true if Books.app is running, false otherwise
    func isBooksAppRunning() -> Bool {
        let runningApps = NSWorkspace.shared.runningApplications
        return runningApps.contains { app in
            app.bundleIdentifier == "com.apple.iBooksX"
        }
    }

    
    // MARK: - Private Helpers
    
    /// Executes an AppleScript and returns the result as a string
    /// - Parameter source: The AppleScript source code to execute
    /// - Returns: The script result as a string, or nil if execution failed
    private func executeAppleScript(_ source: String) async -> String? {
        return await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                var error: NSDictionary?
                let script = NSAppleScript(source: source)
                
                guard let result = script?.executeAndReturnError(&error) else {
                    // Log error for debugging if needed
                    if let error = error {
                        print("AppleScript error: \(error)")
                    }
                    continuation.resume(returning: nil)
                    return
                }
                
                // Get the string value from the result
                let stringValue = result.stringValue
                
                // Return nil if empty string or whitespace only
                if let value = stringValue, !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    continuation.resume(returning: value)
                } else {
                    continuation.resume(returning: nil)
                }
            }
        }
    }
}
