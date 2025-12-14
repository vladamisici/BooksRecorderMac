//
//  AudioCaptureService.swift
//  BooksAudioRecorder
//
//  Handles system audio capture using ScreenCaptureKit and writes to M4A files.
//

import Foundation
import ScreenCaptureKit
import AVFoundation
import CoreMedia

/// Protocol defining audio capture capabilities
protocol AudioCaptureServiceProtocol {
    var isCapturing: Bool { get }
    func startCapture(outputURL: URL) async throws
    func stopCapture() async throws -> URL
}

/// Service that captures system audio using ScreenCaptureKit and writes to M4A files
class AudioCaptureService: NSObject, AudioCaptureServiceProtocol {
    
    // MARK: - Properties
    
    private(set) var isCapturing: Bool = false
    
    private var stream: SCStream?
    private var assetWriter: AVAssetWriter?
    private var audioInput: AVAssetWriterInput?
    private var outputURL: URL?
    private var hasReceivedAudio: Bool = false
    
    // Audio format settings: 44.1kHz, stereo
    private let sampleRate: Double = 44100.0
    private let channelCount: Int = 2
    
    // MARK: - Stream Configuration (Task 6.1)
    
    /// Creates an SCStreamConfiguration for audio-only capture
    private func createStreamConfiguration() -> SCStreamConfiguration {
        let config = SCStreamConfiguration()
        
        // Disable video capture - we only want audio
        config.capturesAudio = true
        config.excludesCurrentProcessAudio = false
        
        // Set minimum frame size since we're not capturing video
        config.width = 2
        config.height = 2
        
        // Audio settings: 44.1kHz stereo
        config.sampleRate = Int(sampleRate)
        config.channelCount = channelCount
        
        return config
    }
    
    /// Creates a content filter for capturing all system audio
    private func createContentFilter() async throws -> SCContentFilter {
        // Get available content
        let availableContent = try await SCShareableContent.excludingDesktopWindows(
            false,
            onScreenWindowsOnly: false
        )
        
        // Get the main display for audio capture
        guard let display = availableContent.displays.first else {
            throw RecorderError.audioCaptureFailed("No display available for audio capture")
        }
        
        // Create filter to capture display audio (system audio)
        let filter = SCContentFilter(display: display, excludingWindows: [])
        return filter
    }

    
    // MARK: - AVAssetWriter Setup (Task 6.2)
    
    /// Configures AVAssetWriter for M4A output with AAC codec
    private func setupAssetWriter(outputURL: URL) throws {
        // Create asset writer for M4A file type
        assetWriter = try AVAssetWriter(outputURL: outputURL, fileType: .m4a)
        
        // AAC audio settings
        let audioSettings: [String: Any] = [
            AVFormatIDKey: kAudioFormatMPEG4AAC,
            AVSampleRateKey: sampleRate,
            AVNumberOfChannelsKey: channelCount,
            AVEncoderBitRateKey: 128000 // 128 kbps
        ]
        
        // Create audio input
        audioInput = AVAssetWriterInput(
            mediaType: .audio,
            outputSettings: audioSettings
        )
        audioInput?.expectsMediaDataInRealTime = true
        
        guard let audioInput = audioInput,
              let assetWriter = assetWriter else {
            throw RecorderError.audioCaptureFailed("Failed to create audio writer components")
        }
        
        if assetWriter.canAdd(audioInput) {
            assetWriter.add(audioInput)
        } else {
            throw RecorderError.audioCaptureFailed("Cannot add audio input to asset writer")
        }
    }
    
    // MARK: - Start/Stop Capture (Task 6.3)
    
    /// Starts capturing system audio and writing to the specified output URL
    /// - Parameter outputURL: The URL where the M4A file will be saved
    func startCapture(outputURL: URL) async throws {
        guard !isCapturing else {
            throw RecorderError.audioCaptureFailed("Already capturing audio")
        }
        
        self.outputURL = outputURL
        self.hasReceivedAudio = false
        
        // Set up the asset writer
        try setupAssetWriter(outputURL: outputURL)
        
        // Create stream configuration and content filter
        let config = createStreamConfiguration()
        let filter = try await createContentFilter()
        
        // Create and configure the stream
        stream = SCStream(filter: filter, configuration: config, delegate: self)
        
        guard let stream = stream else {
            throw RecorderError.audioCaptureFailed("Failed to create capture stream")
        }
        
        // Add audio output handler
        try stream.addStreamOutput(self, type: .audio, sampleHandlerQueue: .global(qos: .userInitiated))
        
        // Start the asset writer
        guard let assetWriter = assetWriter else {
            throw RecorderError.audioCaptureFailed("Asset writer not initialized")
        }
        
        assetWriter.startWriting()
        assetWriter.startSession(atSourceTime: .zero)
        
        // Start the stream
        try await stream.startCapture()
        
        isCapturing = true
    }
    
    /// Stops capturing audio and finalizes the output file
    /// - Returns: The URL of the saved audio file
    func stopCapture() async throws -> URL {
        guard isCapturing else {
            throw RecorderError.audioCaptureFailed("Not currently capturing")
        }
        
        guard let outputURL = outputURL else {
            throw RecorderError.audioCaptureFailed("No output URL set")
        }
        
        // Stop the stream
        if let stream = stream {
            try await stream.stopCapture()
        }
        
        // Mark audio input as finished
        audioInput?.markAsFinished()
        
        // Finalize the asset writer
        if let assetWriter = assetWriter {
            await assetWriter.finishWriting()
            
            if assetWriter.status == .failed {
                let errorMessage = assetWriter.error?.localizedDescription ?? "Unknown error"
                throw RecorderError.fileWriteFailed(errorMessage)
            }
        }
        
        // Check if we received any audio
        if !hasReceivedAudio {
            // Clean up the empty file
            try? FileManager.default.removeItem(at: outputURL)
            throw RecorderError.noAudioCaptured
        }
        
        // Clean up
        cleanup()
        
        return outputURL
    }
    
    /// Cleans up resources after capture ends
    private func cleanup() {
        stream = nil
        assetWriter = nil
        audioInput = nil
        isCapturing = false
    }
}


// MARK: - SCStreamDelegate

extension AudioCaptureService: SCStreamDelegate {
    
    func stream(_ stream: SCStream, didStopWithError error: Error) {
        print("Stream stopped with error: \(error.localizedDescription)")
        cleanup()
    }
}

// MARK: - SCStreamOutput

extension AudioCaptureService: SCStreamOutput {
    
    func stream(_ stream: SCStream, didOutputSampleBuffer sampleBuffer: CMSampleBuffer, of type: SCStreamOutputType) {
        // Only process audio samples
        guard type == .audio else { return }
        
        // Ensure the sample buffer is valid and ready
        guard sampleBuffer.isValid,
              CMSampleBufferDataIsReady(sampleBuffer) else {
            return
        }
        
        // Check if audio input is ready for more data
        guard let audioInput = audioInput,
              audioInput.isReadyForMoreMediaData else {
            return
        }
        
        // Adjust timing for the sample buffer
        let adjustedBuffer = adjustSampleBufferTiming(sampleBuffer)
        
        // Append the sample buffer to the audio input
        if audioInput.append(adjustedBuffer ?? sampleBuffer) {
            hasReceivedAudio = true
        }
    }
    
    /// Adjusts sample buffer timing to start from zero
    private func adjustSampleBufferTiming(_ sampleBuffer: CMSampleBuffer) -> CMSampleBuffer? {
        // Get the presentation timestamp
        var timingInfo = CMSampleTimingInfo()
        guard CMSampleBufferGetSampleTimingInfo(sampleBuffer, at: 0, timingInfoOut: &timingInfo) == noErr else {
            return nil
        }
        
        // Create a new sample buffer with adjusted timing if needed
        var newSampleBuffer: CMSampleBuffer?
        var newTimingInfo = timingInfo
        
        CMSampleBufferCreateCopyWithNewTiming(
            allocator: kCFAllocatorDefault,
            sampleBuffer: sampleBuffer,
            sampleTimingEntryCount: 1,
            sampleTimingArray: &newTimingInfo,
            sampleBufferOut: &newSampleBuffer
        )
        
        return newSampleBuffer
    }
}
