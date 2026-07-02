import Foundation
import Combine
import AVFoundation
import SoundAnalysis
import CoreML

final class AudioClassifier: NSObject, ObservableObject {
    @Published var statusMessage: String = "Pronto para iniciar"
    @Published var topLabel: String = "-"
    @Published var topConfidence: Double = 0.0
    @Published var isRunning: Bool = false
    @Published var hasFinalResult: Bool = false
    @Published var countdown: Int = 0

    private let audioEngine = AVAudioEngine()
    private var analyzer: SNAudioStreamAnalyzer?
    private var resultsObserver: ResultsObserver?
    private let analysisQueue = DispatchQueue(label: "br.com.pedrooliveira.RespiraBem.analysis")

    private var request: SNClassifySoundRequest?

    private var classificationCounts: [String: Int] = [:]
    private var confidenceSums: [String: Double] = [:]
    private var confidenceScores: [String: Double] = [:]
    private var totalClassifications: Int = 0

    private var analysisStartTime: Date?

    private let minimumConfidenceToCount: Double = 0.55
    private let minimumWinnerShare: Double = 0.45
    private let minimumScoreMargin: Double = 0.12

    private var countdownTimer: Timer?
    private var analysisWorkItem: DispatchWorkItem?

    private let analysisDuration: Int = 8

    func start() {
        if isRunning { return }

        resetCurrentAnalysis()
        requestMicrophonePermissionAndStart()
    }

    func stop() {
        countdownTimer?.invalidate()
        countdownTimer = nil
        analysisWorkItem?.cancel()
        analysisWorkItem = nil

        audioEngine.inputNode.removeTap(onBus: 0)
        audioEngine.stop()

        analyzer = nil
        request = nil
        resultsObserver = nil

        do {
            try AVAudioSession.sharedInstance().setActive(false)
        } catch {
            print("Erro ao desativar sessão de áudio: \(error.localizedDescription)")
        }

        DispatchQueue.main.async {
            self.isRunning = false
            self.countdown = 0
        }
    }

    private func resetCurrentAnalysis() {
        classificationCounts = [:]
        confidenceSums = [:]
        confidenceScores = [:]
        totalClassifications = 0
        analysisStartTime = Date()

        DispatchQueue.main.async {
            self.topLabel = "-"
            self.topConfidence = 0.0
            self.hasFinalResult = false
            self.countdown = self.analysisDuration
            self.statusMessage = "Preparando análise..."
        }
    }

    private func requestMicrophonePermissionAndStart() {
        AVAudioSession.sharedInstance().requestRecordPermission { granted in
            DispatchQueue.main.async {
                if granted {
                    self.startAudioEngine()
                } else {
                    self.statusMessage = "Permissão do microfone negada"
                    self.isRunning = false
                }
            }
        }
    }

    private func startAudioEngine() {
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.record, mode: .measurement, options: [])
            try session.setActive(true)

            let inputNode = audioEngine.inputNode
            let format = inputNode.outputFormat(forBus: 0)

            guard let modelURL = findCompiledModelURL(named: "RespiraBem_v2") else {
                DispatchQueue.main.async {
                    self.statusMessage = "Modelo RespiraBem_v2 não encontrado no app"
                    self.isRunning = false
                }

                print("Modelo RespiraBem_v2 não encontrado no bundle.")
                print("Resource path:", Bundle.main.resourcePath ?? "sem resourcePath")

                if let resourcePath = Bundle.main.resourcePath {
                    let files = FileManager.default.enumerator(atPath: resourcePath)?.allObjects as? [String] ?? []
                    print("Arquivos no bundle:")
                    files.forEach { print($0) }
                }

                return
            }

            print("Modelo encontrado em:", modelURL.path)

            let model = try MLModel(contentsOf: modelURL)
            let request = try SNClassifySoundRequest(mlModel: model)
            request.overlapFactor = 0.5
            self.request = request

            let analyzer = SNAudioStreamAnalyzer(format: format)
            let observer = ResultsObserver(owner: self)

            try analyzer.add(request, withObserver: observer)

            self.resultsObserver = observer
            self.analyzer = analyzer

            inputNode.removeTap(onBus: 0)

            inputNode.installTap(onBus: 0, bufferSize: 8192, format: format) { [weak self] buffer, time in
                guard let self = self, let analyzer = self.analyzer else { return }

                self.analysisQueue.async {
                    analyzer.analyze(buffer, atAudioFramePosition: time.sampleTime)
                }
            }

            audioEngine.prepare()
            try audioEngine.start()

            DispatchQueue.main.async {
                self.isRunning = true
                self.statusMessage = "Classificando... mantenha o áudio estável"
                self.startCountdown()
            }

            let workItem = DispatchWorkItem { [weak self] in
                self?.finishAnalysisWindow()
            }

            self.analysisWorkItem = workItem

            DispatchQueue.main.asyncAfter(
                deadline: .now() + .seconds(analysisDuration),
                execute: workItem
            )

        } catch {
            DispatchQueue.main.async {
                self.statusMessage = "Erro ao iniciar áudio: \(error.localizedDescription)"
                self.isRunning = false
            }

            print("Erro ao iniciar áudio:", error.localizedDescription)
        }
    }

    private func startCountdown() {
        countdownTimer?.invalidate()
        countdown = analysisDuration

        countdownTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] timer in
            guard let self else { return }

            if self.countdown > 0 {
                self.countdown -= 1
                self.statusMessage = "Classificando... \(self.countdown)s restantes"
            } else {
                timer.invalidate()
            }
        }
    }

    private func finishAnalysisWindow() {
        DispatchQueue.main.async {
            self.countdownTimer?.invalidate()
            self.countdownTimer = nil
        }

        stopAudioOnly()
        calculateFinalResult()
    }

    private func stopAudioOnly() {
        audioEngine.inputNode.removeTap(onBus: 0)
        audioEngine.stop()

        analyzer = nil
        request = nil
        resultsObserver = nil

        do {
            try AVAudioSession.sharedInstance().setActive(false)
        } catch {
            print("Erro ao desativar sessão de áudio: \(error.localizedDescription)")
        }
    }

    private func calculateFinalResult() {
        let finalLabel: String
        let finalConfidence: Double

        let totalScore = confidenceScores.values.reduce(0.0, +)

        if totalClassifications == 0 || confidenceScores.isEmpty || totalScore == 0 {
            finalLabel = "Inconclusivo"
            finalConfidence = 0.0
        } else {
            let sortedScores = confidenceScores.sorted { $0.value > $1.value }

            let winner = sortedScores[0]
            let second = sortedScores.count > 1 ? sortedScores[1] : nil

            let winnerLabel = winner.key
            let winnerScore = winner.value
            let winnerShare = winnerScore / totalScore

            let secondScore = second?.value ?? 0.0
            let scoreMargin = (winnerScore - secondScore) / totalScore

            let winnerCount = classificationCounts[winnerLabel] ?? 1
            let averageConfidence = (confidenceSums[winnerLabel] ?? 0.0) / Double(max(winnerCount, 1))

            if winnerShare < minimumWinnerShare || scoreMargin < minimumScoreMargin {
                finalLabel = "Inconclusivo"
                finalConfidence = averageConfidence
            } else {
                finalLabel = winnerLabel
                finalConfidence = averageConfidence
            }
        }

        DispatchQueue.main.async {
            self.topLabel = finalLabel
            self.topConfidence = finalConfidence
            self.isRunning = false
            self.hasFinalResult = true
            self.countdown = 0

            if finalLabel == "Inconclusivo" {
                self.statusMessage = "Não foi possível obter uma classificação estável. Tente novamente em um ambiente mais silencioso."
            } else {
                self.statusMessage = "Resultado estabilizado após \(self.analysisDuration)s de análise"
            }
        }

        print("Resultado final:", finalLabel)
        print("Contagens:", classificationCounts)
        print("Scores:", confidenceScores)
        print("Total de classificações:", totalClassifications)
    }

    private func findCompiledModelURL(named modelName: String) -> URL? {
        if let directURL = Bundle.main.url(forResource: modelName, withExtension: "mlmodelc") {
            return directURL
        }

        guard let resourcePath = Bundle.main.resourcePath else {
            return nil
        }

        let resourceURL = URL(fileURLWithPath: resourcePath)

        guard let enumerator = FileManager.default.enumerator(atPath: resourcePath) else {
            return nil
        }

        let expectedName = "\(modelName).mlmodelc"
            .replacingOccurrences(of: " ", with: "")

        for case let file as String in enumerator {
            let normalizedFile = file.replacingOccurrences(of: " ", with: "")

            if normalizedFile.hasSuffix(expectedName) {
                return resourceURL.appendingPathComponent(file)
            }
        }

        return nil
    }

    fileprivate func handleClassification(_ classification: SNClassification) {
        guard isRunning else { return }

        if let start = analysisStartTime {
            let elapsed = Date().timeIntervalSince(start)

            // Ignora o primeiro segundo para evitar instabilidade inicial do microfone/modelo.
            if elapsed < 1.0 {
                return
            }
        }

        let label = classification.identifier
        let confidence = classification.confidence

        // Ignora predições fracas.
        guard confidence >= minimumConfidenceToCount else {
            return
        }

        classificationCounts[label, default: 0] += 1
        confidenceSums[label, default: 0.0] += confidence

        // Voto ponderado: predições com maior confiança valem mais.
        confidenceScores[label, default: 0.0] += confidence

        totalClassifications += 1

        DispatchQueue.main.async {
            self.statusMessage = "Classificando... \(self.countdown)s restantes"
        }
    }
}

final class ResultsObserver: NSObject, SNResultsObserving {
    weak var owner: AudioClassifier?

    init(owner: AudioClassifier) {
        self.owner = owner
    }

    func request(_ request: SNRequest, didProduce result: SNResult) {
        guard let result = result as? SNClassificationResult,
              let best = result.classifications.first else {
            return
        }

        owner?.handleClassification(best)
    }

    func request(_ request: SNRequest, didFailWithError error: Error) {
        DispatchQueue.main.async { [weak self] in
            self?.owner?.statusMessage = "Erro na análise: \(error.localizedDescription)"
            self?.owner?.isRunning = false
        }

        print("Erro na análise:", error.localizedDescription)
    }

    func requestDidComplete(_ request: SNRequest) {
        DispatchQueue.main.async { [weak self] in
            self?.owner?.statusMessage = "Análise concluída"
            self?.owner?.isRunning = false
        }
    }
}
