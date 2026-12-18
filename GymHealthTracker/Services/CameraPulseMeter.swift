import Foundation
import AVFoundation
import CoreVideo

/// Mide el pulso con la cámara trasera y el flash (fotopletismografía).
/// Tapando la cámara con la yema del dedo, el brillo rojo sube y baja con cada latido.
/// Sirve para una medición puntual en reposo (entre series), no durante el movimiento.
final class CameraPulseMeter: NSObject, ObservableObject {
    enum Phase: Equatable {
        case idle
        case denied
        case waitingForFinger
        case measuring(progress: Double)
        case done(bpm: Int)
        case failed(String)
    }

    @Published private(set) var phase: Phase = .idle
    /// Señal reciente normalizada (0…1) para dibujar la onda.
    @Published private(set) var wave: [Double] = []

    static let duration: TimeInterval = 20

    private let session = AVCaptureSession()
    private let queue = DispatchQueue(label: "camera.pulse")
    private var device: AVCaptureDevice?
    private var configured = false

    // Solo se tocan en `queue`.
    private var samples: [(t: Double, v: Double)] = []
    private var measureStart: Double?
    private var lastFingerTime: Double = 0

    func start() {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            run()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { ok in
                DispatchQueue.main.async { if ok { self.run() } else { self.phase = .denied } }
            }
        default:
            phase = .denied
        }
    }

    func stop() {
        queue.async {
            self.setTorch(false)
            if self.session.isRunning { self.session.stopRunning() }
            self.samples = []
            self.measureStart = nil
        }
        if case .done = phase { return }
        phase = .idle
    }

    private func run() {
        phase = .waitingForFinger
        wave = []
        queue.async {
            self.samples = []
            self.measureStart = nil
            if !self.configured {
                guard self.configure() else {
                    DispatchQueue.main.async { self.phase = .failed("No se pudo usar la cámara trasera.") }
                    return
                }
                self.configured = true
            }
            if !self.session.isRunning { self.session.startRunning() }
            self.setTorch(true)
        }
    }

    private func configure() -> Bool {
        guard let cam = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
              let input = try? AVCaptureDeviceInput(device: cam) else { return false }
        session.beginConfiguration()
        session.sessionPreset = .low
        guard session.canAddInput(input) else { session.commitConfiguration(); return false }
        session.addInput(input)
        let output = AVCaptureVideoDataOutput()
        output.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA]
        output.alwaysDiscardsLateVideoFrames = true
        output.setSampleBufferDelegate(self, queue: queue)
        guard session.canAddOutput(output) else { session.commitConfiguration(); return false }
        session.addOutput(output)
        session.commitConfiguration()
        device = cam
        if (try? cam.lockForConfiguration()) != nil {
            cam.activeVideoMinFrameDuration = CMTime(value: 1, timescale: 30)
            cam.activeVideoMaxFrameDuration = CMTime(value: 1, timescale: 30)
            cam.unlockForConfiguration()
        }
        return true
    }

    private func setTorch(_ on: Bool) {
        guard let device, device.hasTorch, (try? device.lockForConfiguration()) != nil else { return }
        if on {
            try? device.setTorchModeOn(level: min(0.6, AVCaptureDevice.maxAvailableTorchLevel))
        } else {
            device.torchMode = .off
        }
        device.unlockForConfiguration()
    }

    // MARK: - Procesamiento (en `queue`)

    private func handle(red: Double, green: Double, blue: Double, time: Double) {
        // Con el dedo encima, la imagen es casi toda roja y brillante.
        let finger = red > 140 && green < red * 0.6 && blue < red * 0.6
        if !finger {
            if time - lastFingerTime > 0.6 {
                samples = []
                measureStart = nil
                DispatchQueue.main.async {
                    if case .done = self.phase { return }
                    self.phase = .waitingForFinger
                    self.wave = []
                }
            }
            return
        }
        lastFingerTime = time
        if measureStart == nil { measureStart = time }
        samples.append((time, red))
        let elapsed = time - (measureStart ?? time)

        let recent = samples.suffix(120).map { $0.v }
        let lo = recent.min() ?? 0, hi = recent.max() ?? 1
        let normalized = recent.map { hi > lo ? ($0 - lo) / (hi - lo) : 0.5 }
        let progress = min(1, elapsed / Self.duration)
        DispatchQueue.main.async {
            if case .done = self.phase { return }
            self.wave = normalized
            self.phase = .measuring(progress: progress)
        }

        if elapsed >= Self.duration {
            let result = Self.estimateBPM(samples)
            samples = []
            measureStart = nil
            setTorch(false)
            session.stopRunning()
            DispatchQueue.main.async {
                if let result {
                    self.phase = .done(bpm: result)
                } else {
                    self.phase = .failed("No se pudo leer bien el pulso. Apoyá el dedo sin apretar, quedate quieto y probá de nuevo.")
                }
            }
        }
    }

    /// Quita la tendencia, suaviza y cuenta picos. Devuelve la mediana de los intervalos.
    static func estimateBPM(_ samples: [(t: Double, v: Double)]) -> Int? {
        guard samples.count > 90, let t0 = samples.first?.t, let t1 = samples.last?.t, t1 - t0 > 8 else { return nil }
        let values = samples.map { $0.v }
        let fps = Double(samples.count) / (t1 - t0)
        let trendWindow = max(3, Int(fps * 1.0))
        let smoothWindow = max(1, Int(fps * 0.12))

        func movingAverage(_ x: [Double], _ w: Int) -> [Double] {
            var out = [Double](repeating: 0, count: x.count)
            var sum = 0.0
            for i in 0..<x.count {
                sum += x[i]
                if i >= w { sum -= x[i - w] }
                out[i] = sum / Double(min(i + 1, w))
            }
            return out
        }

        let trend = movingAverage(values, trendWindow)
        // La sangre oscurece la imagen: invertimos para que el latido sea un pico.
        let detrended = zip(values, trend).map { $1 - $0 }
        let smooth = movingAverage(detrended, smoothWindow)
        let std = sqrt(smooth.map { $0 * $0 }.reduce(0, +) / Double(smooth.count))
        guard std > 0 else { return nil }

        let minGap = 60.0 / 200.0 // hasta 200 lpm
        var peaks: [Double] = []
        let start = trendWindow // descarta el arranque
        if smooth.count > start + 2 {
            for i in (start + 1)..<(smooth.count - 1) where smooth[i] > smooth[i - 1] && smooth[i] >= smooth[i + 1] && smooth[i] > 0.3 * std {
                let t = samples[i].t
                if let last = peaks.last, t - last < minGap { continue }
                peaks.append(t)
            }
        }
        guard peaks.count >= 6 else { return nil }
        let intervals = zip(peaks.dropFirst(), peaks).map { $0 - $1 }.sorted()
        let median = intervals[intervals.count / 2]
        let bpm = 60 / median
        guard bpm >= 40, bpm <= 200 else { return nil }
        return Int(bpm.rounded())
    }
}

extension CameraPulseMeter: AVCaptureVideoDataOutputSampleBufferDelegate {
    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        guard let buffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        let time = CMSampleBufferGetPresentationTimeStamp(sampleBuffer).seconds
        CVPixelBufferLockBaseAddress(buffer, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(buffer, .readOnly) }
        guard let base = CVPixelBufferGetBaseAddress(buffer) else { return }
        let width = CVPixelBufferGetWidth(buffer)
        let height = CVPixelBufferGetHeight(buffer)
        let rowBytes = CVPixelBufferGetBytesPerRow(buffer)
        let ptr = base.assumingMemoryBound(to: UInt8.self)

        // Promedio del centro de la imagen, salteando píxeles.
        var r = 0.0, g = 0.0, b = 0.0, n = 0.0
        let x0 = width / 4, x1 = width * 3 / 4, y0 = height / 4, y1 = height * 3 / 4
        var y = y0
        while y < y1 {
            var x = x0
            while x < x1 {
                let p = ptr + y * rowBytes + x * 4 // BGRA
                b += Double(p[0]); g += Double(p[1]); r += Double(p[2])
                n += 1
                x += 4
            }
            y += 4
        }
        guard n > 0 else { return }
        handle(red: r / n, green: g / n, blue: b / n, time: time)
    }
}
