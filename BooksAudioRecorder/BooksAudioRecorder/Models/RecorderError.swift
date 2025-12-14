//
//  RecorderError.swift
//  BooksAudioRecorder
//
//  Error types for the recording system
//

import Foundation

/// Permission types that may be required by the app
enum PermissionType: String {
    case screenRecording = "Screen Recording"
    case accessibility = "Accessibility"
}

/// Errors that can occur during recording operations
enum RecorderError: LocalizedError {
    case permissionDenied(PermissionType)
    case booksAppNotRunning
    case audioCaptureFailed(String)
    case fileWriteFailed(String)
    case noAudioCaptured
    
    var errorDescription: String? {
        switch self {
        case .permissionDenied(let type):
            return "\(type.rawValue) permission is required. Please enable it in System Settings."
        case .booksAppNotRunning:
            return "Books app is not running. Please open a book and start text-to-speech first."
        case .audioCaptureFailed(let reason):
            return "Failed to capture audio: \(reason)"
        case .fileWriteFailed(let reason):
            return "Failed to save recording: \(reason)"
        case .noAudioCaptured:
            return "No audio was captured. Make sure text-to-speech is playing in the Books app."
        }
    }
    
    var recoverySuggestion: String? {
        switch self {
        case .permissionDenied(let type):
            return "Open System Settings > Privacy & Security > \(type.rawValue) and enable Books Audio Recorder."
        case .booksAppNotRunning:
            return "Open the Books app, select a book, and start the text-to-speech feature."
        case .audioCaptureFailed:
            return "Try restarting the app or checking your audio settings."
        case .fileWriteFailed:
            return "Check that you have write permissions to the save location."
        case .noAudioCaptured:
            return "Ensure the Books app is actively reading aloud before starting a recording."
        }
    }
}
