import AVFoundation

nonisolated enum CameraError: Error {
    case unavailable
    case busy
    case failed
}

// MARK: - CameraSession

nonisolated final class CameraSession: NSObject, @unchecked Sendable {

    let session = AVCaptureSession()

    private let queue = DispatchQueue(label: "com.journus.camera")
    private let photoOutput = AVCapturePhotoOutput()
    private let movieOutput = AVCaptureMovieFileOutput()
    private var input: AVCaptureDeviceInput?
    private var audioInput: AVCaptureDeviceInput?
    private var rotation: AVCaptureDevice.RotationCoordinator?
    private var photoContinuation: CheckedContinuation<Data, Error>?
    private var videoContinuation: CheckedContinuation<URL, Error>?
    private var onRecordingStart: (@Sendable () -> Void)?
    private var isStopRequested = false

    // MARK: - Control

    func start() async -> Bool {
        await withCheckedContinuation { result in
            queue.async {
                let isReady = self.input != nil || self.configure(position: .back)
                if isReady, !self.session.isRunning {
                    self.session.startRunning()
                }
                result.resume(returning: isReady)
            }
        }
    }

    func stop() {
        queue.async {
            if self.session.isRunning {
                self.session.stopRunning()
            }
        }
    }

    func flip() {
        queue.async {
            guard let input = self.input, !self.movieOutput.isRecording else { return }
            _ = self.configure(position: input.device.position == .back ? .front : .back)
        }
    }

    // MARK: - Photo

    func capture(flashMode: AVCaptureDevice.FlashMode) async throws -> Data {
        try await withCheckedThrowingContinuation { continuation in
            queue.async {
                guard self.session.isRunning, self.input != nil else {
                    return continuation.resume(throwing: CameraError.unavailable)
                }
                guard self.photoContinuation == nil, self.videoContinuation == nil else {
                    return continuation.resume(throwing: CameraError.busy)
                }
                self.photoContinuation = continuation
                let settings = AVCapturePhotoSettings()
                if self.photoOutput.supportedFlashModes.contains(flashMode) {
                    settings.flashMode = flashMode
                }
                self.rotate(self.photoOutput)
                self.photoOutput.capturePhoto(with: settings, delegate: self)
            }
        }
    }

    // MARK: - Video

    func record(withAudio: Bool, onStart: @escaping @Sendable () -> Void) async throws -> URL {
        try await withCheckedThrowingContinuation { continuation in
            queue.async {
                guard self.session.isRunning, self.input != nil else {
                    return continuation.resume(throwing: CameraError.unavailable)
                }
                guard self.photoContinuation == nil, self.videoContinuation == nil else {
                    return continuation.resume(throwing: CameraError.busy)
                }
                self.isStopRequested = false
                guard self.addMovieOutput(withAudio: withAudio) else {
                    self.removeMovieOutput()
                    return continuation.resume(throwing: CameraError.failed)
                }
                self.videoContinuation = continuation
                self.onRecordingStart = onStart
                self.rotate(self.movieOutput)
                // 600 là số khung thời gian mỗi giây mặc định của video
                self.movieOutput.maxRecordedDuration = CMTime(seconds: AppDefaults.maxVideoDuration, preferredTimescale: 600)
                let url = FileManager.default.temporaryDirectory.appending(path: "\(UUID().uuidString).mov")
                self.movieOutput.startRecording(to: url, recordingDelegate: self)
            }
        }
    }

    func stopRecording() {
        queue.async {
            self.isStopRequested = true
            if self.movieOutput.isRecording {
                self.movieOutput.stopRecording()
            }
        }
    }

    private func addMovieOutput(withAudio: Bool) -> Bool {
        session.beginConfiguration()
        defer { session.commitConfiguration() }
        session.sessionPreset = session.canSetSessionPreset(.hd1920x1080) ? .hd1920x1080 : .high
        if withAudio, let device = AVCaptureDevice.default(for: .audio),
           let input = try? AVCaptureDeviceInput(device: device), session.canAddInput(input) {
            session.addInput(input)
            audioInput = input
        }
        guard session.canAddOutput(movieOutput) else { return false }
        session.addOutput(movieOutput)
        return true
    }

    private func removeMovieOutput() {
        session.beginConfiguration()
        defer { session.commitConfiguration() }
        session.removeOutput(movieOutput)
        if let audioInput {
            session.removeInput(audioInput)
        }
        audioInput = nil
        session.sessionPreset = .photo
    }

    // MARK: - Configure

    private func configure(position: AVCaptureDevice.Position) -> Bool {
        guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: position),
              let newInput = try? AVCaptureDeviceInput(device: device) else { return false }
        session.beginConfiguration()
        defer { session.commitConfiguration() }

        session.sessionPreset = .photo
        let oldInput = input
        if let oldInput {
            session.removeInput(oldInput)
        }
        guard session.canAddInput(newInput) else {
            if let oldInput { session.addInput(oldInput) }
            return false
        }
        session.addInput(newInput)
        if !session.outputs.contains(photoOutput) {
            guard session.canAddOutput(photoOutput) else {
                session.removeInput(newInput)
                return false
            }
            session.addOutput(photoOutput)
        }
        input = newInput
        rotation = AVCaptureDevice.RotationCoordinator(device: device, previewLayer: nil)
        return true
    }

    private func rotate(_ output: AVCaptureOutput) {
        guard let connection = output.connection(with: .video),
              let angle = rotation?.videoRotationAngleForHorizonLevelCapture,
              connection.isVideoRotationAngleSupported(angle) else { return }
        connection.videoRotationAngle = angle
    }
}

// MARK: - AVCapturePhotoCaptureDelegate

nonisolated extension CameraSession: AVCapturePhotoCaptureDelegate {

    func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: Error?) {
        let data = error == nil ? photo.fileDataRepresentation() : nil
        queue.async {
            guard let data else { return self.finishPhoto(.failure(CameraError.failed)) }
            self.finishPhoto(.success(data))
        }
    }

    func photoOutput(
        _ output: AVCapturePhotoOutput,
        didFinishCaptureFor resolvedSettings: AVCaptureResolvedPhotoSettings,
        error: Error?
    ) {
        queue.async { self.finishPhoto(.failure(CameraError.failed)) }
    }

    private func finishPhoto(_ result: Result<Data, Error>) {
        photoContinuation?.resume(with: result)
        photoContinuation = nil
    }
}

// MARK: - AVCaptureFileOutputRecordingDelegate

nonisolated extension CameraSession: AVCaptureFileOutputRecordingDelegate {

    func fileOutput(_ output: AVCaptureFileOutput, didStartRecordingTo fileURL: URL, from connections: [AVCaptureConnection]) {
        queue.async {
            self.onRecordingStart?()
            self.onRecordingStart = nil
            if self.isStopRequested {
                self.movieOutput.stopRecording()
            }
        }
    }

    func fileOutput(
        _ output: AVCaptureFileOutput,
        didFinishRecordingTo outputFileURL: URL,
        from connections: [AVCaptureConnection],
        error: Error?
    ) {
        let isFinished = (error as NSError?)?.userInfo[AVErrorRecordingSuccessfullyFinishedKey] as? Bool ?? (error == nil)
        let isDiskFull = (error as? AVError)?.code == .diskFull
        queue.async {
            self.removeMovieOutput()
            self.onRecordingStart = nil
            if isFinished {
                self.videoContinuation?.resume(returning: outputFileURL)
            } else {
                try? FileManager.default.removeItem(at: outputFileURL)
                self.videoContinuation?.resume(throwing: isDiskFull ? CocoaError(.fileWriteOutOfSpace) : CameraError.failed)
            }
            self.videoContinuation = nil
        }
    }
}
