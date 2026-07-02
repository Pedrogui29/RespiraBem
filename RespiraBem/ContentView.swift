import SwiftUI
import Combine

struct ContentView: View {
    @StateObject private var classifier = AudioClassifier()

    var body: some View {
        TabView {
            analysisView
                .tabItem {
                    Image(systemName: "waveform.path.ecg")
                    Text("Análise")
                }

            InfoView()
                .tabItem {
                    Image(systemName: "info.circle.fill")
                    Text("Informações")
                }

            TipsView()
                .tabItem {
                    Image(systemName: "heart.text.square.fill")
                    Text("Dicas")
                }
        }
    }

    private var analysisView: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(.systemBackground),
                    resultColor.opacity(0.18)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            ScrollView {
                VStack(spacing: 28) {
                    headerView
                    resultCard
                    statusCard
                    actionButton
                    disclaimerView
                }
                .padding()
            }
        }
        .animation(.easeInOut(duration: 0.25), value: classifier.topLabel)
        .animation(.easeInOut(duration: 0.25), value: classifier.isRunning)
        .animation(.easeInOut(duration: 0.25), value: classifier.hasFinalResult)
    }

    private var headerView: some View {
        VStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(Color.blue.opacity(0.12))
                    .frame(width: 92, height: 92)

                Image(systemName: "lungs.fill")
                    .font(.system(size: 44))
                    .foregroundStyle(.blue)
            }

            VStack(spacing: 6) {
                Text("RespiraBem")
                    .font(.system(size: 36, weight: .bold))
                    .foregroundStyle(.primary)

                Text("Triagem respiratória por áudio")
                    .font(.headline)
                    .foregroundStyle(.secondary)

                Text("Inferência local no iPhone")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.top, 28)
    }

    private var resultCard: some View {
        VStack(spacing: 18) {
            Text(classifier.isRunning ? "Processando áudio" : "Resultado atual")
                .font(.headline)
                .foregroundStyle(.secondary)

            ZStack {
                Circle()
                    .fill(resultColor.opacity(0.16))
                    .frame(width: 150, height: 150)

                Circle()
                    .stroke(resultColor.opacity(0.35), lineWidth: 8)
                    .frame(width: 150, height: 150)

                Image(systemName: resultIcon)
                    .font(.system(size: 58, weight: .semibold))
                    .foregroundStyle(resultColor)
            }

            VStack(spacing: 8) {
                Text(displayLabel)
                    .font(.system(size: 34, weight: .bold))
                    .multilineTextAlignment(.center)
                    .foregroundStyle(resultColor)

                Text(confidenceText)
                    .font(.title3)
                    .foregroundStyle(.secondary)
            }

            ProgressView(value: classifier.topConfidence)
                .tint(resultColor)
                .scaleEffect(x: 1, y: 1.6, anchor: .center)
                .padding(.horizontal, 12)
        }
        .padding(24)
        .frame(maxWidth: .infinity)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 28))
        .shadow(color: resultColor.opacity(0.15), radius: 18, x: 0, y: 10)
    }

    private var statusCard: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(statusColor.opacity(0.18))
                    .frame(width: 44, height: 44)

                Image(systemName: statusIcon)
                    .foregroundStyle(statusColor)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(statusTitle)
                    .font(.headline)

                Text(classifier.statusMessage)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            if classifier.isRunning && classifier.countdown > 0 {
                Text("\(classifier.countdown)s")
                    .font(.headline)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Color(.tertiarySystemBackground))
                    .clipShape(Capsule())
            }
        }
        .padding()
        .frame(maxWidth: .infinity)
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }

    private var actionButton: some View {
        Button {
            classifier.start()
        } label: {
            HStack(spacing: 10) {
                Image(systemName: buttonIcon)

                Text(buttonText)
                    .fontWeight(.bold)
            }
            .font(.headline)
            .frame(maxWidth: .infinity)
            .padding()
            .background(buttonColor)
            .foregroundStyle(.white)
            .clipShape(RoundedRectangle(cornerRadius: 18))
            .shadow(
                color: buttonColor.opacity(0.25),
                radius: 12,
                x: 0,
                y: 8
            )
        }
        .disabled(classifier.isRunning)
        .opacity(classifier.isRunning ? 0.75 : 1.0)
    }

    private var disclaimerView: some View {
        VStack(spacing: 8) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(.orange)

            Text("Protótipo acadêmico")
                .font(.headline)

            Text("Este aplicativo não realiza diagnóstico médico e não substitui avaliação profissional.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding()
    }

    private var statusTitle: String {
        if classifier.isRunning {
            return "Analisando janela de áudio"
        }

        if classifier.hasFinalResult {
            return "Resultado final"
        }

        return "Sistema pronto"
    }

    private var statusIcon: String {
        if classifier.isRunning {
            return "waveform"
        }

        if classifier.hasFinalResult {
            return "checkmark.circle.fill"
        }

        return "pause.fill"
    }

    private var statusColor: Color {
        if classifier.isRunning {
            return .blue
        }

        if classifier.hasFinalResult {
            return .green
        }

        return .gray
    }

    private var buttonText: String {
        if classifier.isRunning {
            return "Classificando..."
        }

        if classifier.hasFinalResult {
            return "Classificar novamente"
        }

        return "Iniciar classificação"
    }

    private var buttonIcon: String {
        if classifier.isRunning {
            return "hourglass"
        }

        if classifier.hasFinalResult {
            return "arrow.clockwise"
        }

        return "mic.fill"
    }

    private var buttonColor: Color {
        if classifier.isRunning {
            return .gray
        }

        if classifier.hasFinalResult {
            return .green
        }

        return .blue
    }

    private var displayLabel: String {
        if classifier.isRunning {
            return "Classificando"
        }

        switch classifier.topLabel {
        case "Saudavel":
            return "Saudável"
        case "Alterado":
            return "Alterado"
        case "Silencio_Ruido":
            return "Silêncio / Ruído"
        case "Inconclusivo":
            return "Inconclusivo"
        default:
            return "Aguardando"
        }
    }

    private var resultColor: Color {
        if classifier.isRunning {
            return .blue
        }

        switch classifier.topLabel {
        case "Saudavel":
            return .green
        case "Alterado":
            return .orange
        case "Silencio_Ruido":
            return .gray
        case "Inconclusivo":
            return .yellow
        default:
            return .blue
        }
    }

    private var resultIcon: String {
        if classifier.isRunning {
            return "hourglass"
        }

        switch classifier.topLabel {
        case "Saudavel":
            return "checkmark.seal.fill"
        case "Alterado":
            return "exclamationmark.triangle.fill"
        case "Silencio_Ruido":
            return "speaker.slash.fill"
        case "Inconclusivo":
            return "questionmark.circle.fill"
        default:
            return "waveform.path.ecg"
        }
    }

    private var confidenceText: String {
        if classifier.isRunning {
            return "Coletando amostras..."
        }

        if classifier.hasFinalResult {
            return "Confiança: \(confidencePercent)%"
        }

        return "Confiança: 0%"
    }

    private var confidencePercent: Int {
        Int(classifier.topConfidence * 100)
    }
}

struct InfoView: View {
    var body: some View {
        NavigationStack {
            ZStack {
                LinearGradient(
                    colors: [
                        Color(.systemBackground),
                        Color.blue.opacity(0.10)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 18) {
                        infoHeader

                        InfoCard(
                            icon: "waveform.path.ecg",
                            color: .blue,
                            title: "O que o RespiraBem faz?",
                            text: "O RespiraBem é um protótipo acadêmico que utiliza o áudio captado pelo microfone do smartphone para apoiar a triagem inicial de padrões respiratórios."
                        )

                        InfoCard(
                            icon: "mic.fill",
                            color: .green,
                            title: "Como usar corretamente",
                            text: "Para melhores resultados, mantenha o celular próximo da região do tórax ou da boca, reduza ruídos ao redor e evite falar durante a análise."
                        )

                        InfoCard(
                            icon: "checkmark.seal.fill",
                            color: .green,
                            title: "Classe Saudável",
                            text: "Indica que o áudio analisado apresentou características mais próximas dos exemplos respiratórios saudáveis utilizados no treinamento do modelo."
                        )

                        InfoCard(
                            icon: "exclamationmark.triangle.fill",
                            color: .orange,
                            title: "Classe Alterado",
                            text: "Indica que o áudio apresentou características semelhantes a padrões respiratórios alterados, como sons adventícios presentes na base de treinamento."
                        )

                        InfoCard(
                            icon: "speaker.slash.fill",
                            color: .gray,
                            title: "Silêncio ou Ruído",
                            text: "Indica que o áudio pode não conter respiração útil para análise ou que há ruído ambiente interferindo na captação."
                        )

                        InfoCard(
                            icon: "iphone",
                            color: .purple,
                            title: "Inferência local",
                            text: "A classificação é executada diretamente no iPhone, sem necessidade de enviar o áudio para servidores externos durante a análise."
                        )

                        InfoCard(
                            icon: "lock.shield.fill",
                            color: .blue,
                            title: "Privacidade",
                            text: "A proposta do projeto prioriza o processamento local, reduzindo a dependência de conexão com a internet e evitando o envio do áudio para a nuvem."
                        )

                        InfoCard(
                            icon: "cross.case.fill",
                            color: .red,
                            title: "Limitações",
                            text: "Este aplicativo não realiza diagnóstico médico. Ele é um protótipo experimental e seus resultados devem ser interpretados apenas como apoio educacional."
                        )
                    }
                    .padding()
                }
            }
            .navigationTitle("Informações")
            .navigationBarTitleDisplayMode(.large)
        }
    }

    private var infoHeader: some View {
        VStack(spacing: 10) {
            ZStack {
                Circle()
                    .fill(Color.blue.opacity(0.12))
                    .frame(width: 82, height: 82)

                Image(systemName: "lungs.fill")
                    .font(.system(size: 38))
                    .foregroundStyle(.blue)
            }

            Text("Entenda sua análise")
                .font(.title2)
                .fontWeight(.bold)

            Text("Informações sobre funcionamento, classes, privacidade e limitações do protótipo.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(.top, 12)
        .padding(.bottom, 8)
    }
}

struct TipsView: View {
    var body: some View {
        NavigationStack {
            ZStack {
                LinearGradient(
                    colors: [
                        Color(.systemBackground),
                        Color.green.opacity(0.10)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 18) {
                        tipsHeader

                        GuidedBreathingCard()

                        TipCard(
                            icon: "wind",
                            color: .blue,
                            title: "Prepare o ambiente",
                            text: "Procure um local calmo, com pouco ruído e sem conversas próximas. Isso ajuda tanto no exercício quanto na captação do áudio pelo aplicativo."
                        )

                        TipCard(
                            icon: "person.fill.checkmark",
                            color: .green,
                            title: "Postura confortável",
                            text: "Sente-se de forma confortável, mantenha os ombros relaxados e evite forçar a respiração. A ideia é respirar de forma calma e controlada."
                        )

                        TipCard(
                            icon: "mouth.fill",
                            color: .purple,
                            title: "Respiração com lábios semicerrados",
                            text: "Inspire pelo nariz de forma tranquila e expire lentamente pela boca, como se estivesse soprando uma vela de maneira suave."
                        )

                        TipCard(
                            icon: "figure.mind.and.body",
                            color: .orange,
                            title: "Respiração diafragmática",
                            text: "Durante a inspiração, tente perceber o abdômen se expandindo suavemente. Na expiração, deixe o ar sair devagar, sem tensão."
                        )

                        TipCard(
                            icon: "exclamationmark.triangle.fill",
                            color: .red,
                            title: "Quando parar",
                            text: "Interrompa o exercício se sentir tontura, dor, desconforto ou falta de ar intensa. Em caso de sintomas importantes, procure atendimento profissional."
                        )

                        TipCard(
                            icon: "cross.case.fill",
                            color: .red,
                            title: "Atenção",
                            text: "As dicas desta tela têm finalidade educativa. Elas não substituem avaliação, orientação ou tratamento médico."
                        )
                    }
                    .padding()
                }
            }
            .navigationTitle("Dicas")
            .navigationBarTitleDisplayMode(.large)
        }
    }

    private var tipsHeader: some View {
        VStack(spacing: 10) {
            ZStack {
                Circle()
                    .fill(Color.green.opacity(0.12))
                    .frame(width: 82, height: 82)

                Image(systemName: "heart.text.square.fill")
                    .font(.system(size: 38))
                    .foregroundStyle(.green)
            }

            Text("Bem-estar respiratório")
                .font(.title2)
                .fontWeight(.bold)

            Text("Dicas simples para melhorar a qualidade da captação e praticar uma respiração mais calma.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(.top, 12)
        .padding(.bottom, 8)
    }
}

struct GuidedBreathingCard: View {
    @State private var isRunning = false
    @State private var totalRemaining = 60
    @State private var phaseRemaining = 2
    @State private var isInhaling = true

    private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        VStack(spacing: 18) {
            HStack {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Exercício guiado")
                        .font(.headline)

                    Text("Inspire por 2s e expire por 4s")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Image(systemName: "timer")
                    .font(.title2)
                    .foregroundStyle(.blue)
            }

            ZStack {
                Circle()
                    .fill(phaseColor.opacity(0.15))
                    .frame(width: isRunning ? 156 : 132, height: isRunning ? 156 : 132)

                Circle()
                    .stroke(phaseColor.opacity(0.35), lineWidth: 8)
                    .frame(width: isRunning ? 156 : 132, height: isRunning ? 156 : 132)

                VStack(spacing: 6) {
                    Text(isRunning ? phaseText : "Pronto")
                        .font(.title)
                        .fontWeight(.bold)
                        .foregroundStyle(phaseColor)

                    Text(isRunning ? "\(phaseRemaining)s" : "1 min")
                        .font(.title3)
                        .foregroundStyle(.secondary)
                }
            }
            .animation(.easeInOut(duration: 0.6), value: isRunning)
            .animation(.easeInOut(duration: 0.6), value: isInhaling)

            ProgressView(value: Double(60 - totalRemaining), total: 60)
                .tint(phaseColor)
                .scaleEffect(x: 1, y: 1.5, anchor: .center)

            Text(isRunning ? "Tempo restante: \(totalRemaining)s" : "Toque em iniciar para começar uma prática curta e tranquila.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            Button {
                if isRunning {
                    stopExercise()
                } else {
                    startExercise()
                }
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: isRunning ? "stop.fill" : "play.fill")

                    Text(isRunning ? "Parar exercício" : "Iniciar exercício")
                        .fontWeight(.bold)
                }
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding()
                .background(isRunning ? Color.red : Color.green)
                .foregroundStyle(.white)
                .clipShape(RoundedRectangle(cornerRadius: 16))
            }
        }
        .padding()
        .frame(maxWidth: .infinity)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 24))
        .shadow(color: phaseColor.opacity(0.12), radius: 16, x: 0, y: 8)
        .onReceive(timer) { _ in
            guard isRunning else { return }
            tickExercise()
        }
    }

    private var phaseText: String {
        isInhaling ? "Inspire" : "Expire"
    }

    private var phaseColor: Color {
        if !isRunning {
            return .blue
        }

        return isInhaling ? .blue : .green
    }

    private func startExercise() {
        totalRemaining = 60
        isInhaling = true
        phaseRemaining = 2
        isRunning = true
    }

    private func stopExercise() {
        isRunning = false
        totalRemaining = 60
        isInhaling = true
        phaseRemaining = 2
    }

    private func tickExercise() {
        if totalRemaining <= 1 {
            stopExercise()
            return
        }

        totalRemaining -= 1
        phaseRemaining -= 1

        if phaseRemaining <= 0 {
            isInhaling.toggle()
            phaseRemaining = isInhaling ? 2 : 4
        }
    }
}

struct InfoCard: View {
    let icon: String
    let color: Color
    let title: String
    let text: String

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            ZStack {
                Circle()
                    .fill(color.opacity(0.15))
                    .frame(width: 46, height: 46)

                Image(systemName: icon)
                    .foregroundStyle(color)
                    .font(.system(size: 20, weight: .semibold))
            }

            VStack(alignment: .leading, spacing: 6) {
                Text(title)
                    .font(.headline)

                Text(text)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer()
        }
        .padding()
        .frame(maxWidth: .infinity)
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }
}

struct TipCard: View {
    let icon: String
    let color: Color
    let title: String
    let text: String

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            ZStack {
                Circle()
                    .fill(color.opacity(0.15))
                    .frame(width: 46, height: 46)

                Image(systemName: icon)
                    .foregroundStyle(color)
                    .font(.system(size: 20, weight: .semibold))
            }

            VStack(alignment: .leading, spacing: 6) {
                Text(title)
                    .font(.headline)

                Text(text)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer()
        }
        .padding()
        .frame(maxWidth: .infinity)
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }
}

#Preview {
    ContentView()
}
