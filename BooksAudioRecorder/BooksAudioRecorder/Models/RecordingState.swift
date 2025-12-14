//
//  RecordingState.swift
//  BooksAudioRecorder
//
//  Core data models for recording state management
//

import Foundation

/// Represents the current status of a recording session
enum RecordingStatus: Equatable {
    case idle
    case preparing
    case recording
    case stopping
    case error(String)
}

/// Represents the complete state of a recording session
struct RecordingState {
    var status: RecordingStatus
    var startTime: Date?
    var bookTitle: String?
    var outputURL: URL?
    
    init(
        status: RecordingStatus = .idle,
        startTime: Date? = nil,
        bookTitle: String? = nil,
        outputURL: URL? = nil
    ) {
        self.status = status
        self.startTime = startTime
        self.bookTitle = bookTitle
        self.outputURL = outputURL
    }
    
    /// Returns the elapsed recording time, or nil if not recording
    var elapsedTime: TimeInterval? {
        guard let start = startTime else { return nil }
        return Date().timeIntervalSince(start)
    }
    
    /// Whether a recording is currently active
    var isRecording: Bool {
        if case .recording = status {
            return true
        }
        return false
    }
}
