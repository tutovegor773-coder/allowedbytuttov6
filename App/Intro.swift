import SwiftUI
import AVFoundation

// MARK: - Цвета лаванды

enum Lavender {
    static let light = Color(red: 0.93, green: 0.90, blue: 0.99)
    static let soft = Color(red: 0.80, green: 0.72, blue: 0.97)
    static let mid = Color(red: 0.66, green: 0.55, blue: 0.92)
    static let deep = Color(red: 0.45, green: 0.33, blue: 0.80)
    static let ink = Color(red: 0.22, green: 0.15, blue: 0.45)
}

// MARK: - Звук заставки

/// Вдохновляющая мелодия заставки (файл intro.m4a внутри приложения).
/// Категория .ambient: в беззвучном режиме iPhone звука не будет.
final class IntroSound {
    static let shared = IntroSound()
    private var player: AVAudioPlayer?

    func play() {
        guard let url = Bundle.main.url(forResource: "intro", withExtension: "m4a") else { return }
        do {
            try AVAudioSession.sharedInstance().setCategory(.ambient)
            try AVAudioSession.sharedInstance().setActive(true)
            let p = try AVAudioPlayer(contentsOf: url)
            p.volume = 1.0
            p.prepareToPlay()
            p.play()
            player = p
        } catch {
            player = nil
        }
    }

    /// Плавно гасит звук, если заставку пропустили касанием.
    func fadeOut() {
        guard let p = player, p.isPlaying else { return }
        p.setVolume(0, fadeDuration: 0.35)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { [weak self] in
            self?.player?.stop()
        }
    }
}

// MARK: - Заставка «Schedule»

/// Заставка в духе короткого логотипного ролика: слово выезжает, вторая часть появляется
/// в скруглённой плашке с пружинным «хлопком», кольцо света, мерцание и зум внутрь плашки.
struct IntroView: View {
    let playSound: Bool
    let onFinish: () -> Void

    @State private var bgOn = false
    @State private var leftIn = false
    @State private var boxIn = false
    @State private var textIn = false
    @State private var ring = false
    @State private var sparkle = false
    @State private var breathe = false
    @State private var zoom = false
    @State private var done = false

    var body: some View {
        ZStack {
            LinearGradient(colors: [Lavender.light, Lavender.soft, Lavender.mid],
                           startPoint: .top, endPoint: .bottom)
                .opacity(bgOn ? 1 : 0)
                .ignoresSafeArea()

            Circle()
                .stroke(Color.white.opacity(0.7), lineWidth: 3)
                .frame(width: 140, height: 140)
                .scaleEffect(ring ? 5 : 0.3)
                .opacity(ring ? 0 : (boxIn ? 0.9 : 0))
                .offset(x: 70)

            ForEach(0..<7, id: \.self) { i in
                Image(systemName: "sparkle")
                    .font(.system(size: CGFloat(14 + (i % 3) * 8)))
                    .foregroundStyle(Color.white)
                    .opacity(sparkle ? (i % 2 == 0 ? 0.95 : 0.35) : 0)
                    .scaleEffect(sparkle ? 1 : 0.2)
                    .offset(x: CGFloat([-120, -60, 20, 110, 130, -140, 60][i]),
                            y: CGFloat([-70, 60, -90, -50, 70, 20, 95][i]))
                    .animation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true).delay(Double(i) * 0.12), value: sparkle)
            }

            logo
                .scaleEffect(zoom ? 22 : (breathe ? 1.05 : 1), anchor: UnitPoint(x: 0.84, y: 0.5))
                .opacity(done ? 0 : 1)
        }
        .opacity(done ? 0 : 1)
        .contentShape(Rectangle())
        .onTapGesture { skip() }
        .task { await run() }
    }

    private var logo: some View {
        HStack(spacing: 6) {
            Text("Sched")
                .font(.system(size: 52, weight: .heavy, design: .rounded))
                .foregroundStyle(Lavender.ink)
                .lineLimit(1)
                .offset(x: leftIn ? 0 : -150)
                .opacity(leftIn ? 1 : 0)
            Text("ule")
                .font(.system(size: 52, weight: .heavy, design: .rounded))
                .foregroundStyle(Color.white)
                .lineLimit(1)
                .padding(.horizontal, 10)
                .padding(.vertical, 2)
                .scaleEffect(textIn ? 1 : 0.4)
                .opacity(textIn ? 1 : 0)
                .background(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(LinearGradient(colors: [Lavender.mid, Lavender.deep],
                                             startPoint: .topLeading, endPoint: .bottomTrailing))
                        .shadow(color: Lavender.deep.opacity(0.45), radius: 14, y: 6)
                        .scaleEffect(x: boxIn ? 1 : 0.001, y: boxIn ? 1 : 0.55, anchor: .leading)
                )
        }
        .fixedSize()
    }

    @MainActor
    private func run() async {
        if playSound { IntroSound.shared.play() }
        withAnimation(.easeOut(duration: 0.35)) { bgOn = true }
        try? await Task.sleep(nanoseconds: 250_000_000)
        withAnimation(.spring(response: 0.55, dampingFraction: 0.72)) { leftIn = true }
        try? await Task.sleep(nanoseconds: 650_000_000)
        withAnimation(.spring(response: 0.5, dampingFraction: 0.6)) { boxIn = true }
        withAnimation(.spring(response: 0.45, dampingFraction: 0.55).delay(0.12)) { textIn = true }
        withAnimation(.easeOut(duration: 1.1)) { ring = true }
        try? await Task.sleep(nanoseconds: 600_000_000)
        sparkle = true
        withAnimation(.easeInOut(duration: 1.0).repeatForever(autoreverses: true)) { breathe = true }
        try? await Task.sleep(nanoseconds: 1_700_000_000)
        guard !done else { return }
        withAnimation(.easeIn(duration: 0.85)) { zoom = true }
        try? await Task.sleep(nanoseconds: 650_000_000)
        guard !done else { return }
        withAnimation(.easeOut(duration: 0.35)) { done = true }
        try? await Task.sleep(nanoseconds: 380_000_000)
        onFinish()
    }

    private func skip() {
        guard !done else { return }
        IntroSound.shared.fadeOut()
        withAnimation(.easeOut(duration: 0.25)) { done = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.28) { onFinish() }
    }
}

// MARK: - Приветствие по времени суток

enum Greeting {
    static func text(for date: Date, name: String) -> String {
        let hour = Calendar.current.component(.hour, from: date)
        let base: String
        switch hour {
        case 5..<12: base = "Доброе утро"
        case 12..<18: base = "Добрый день"
        case 18..<23: base = "Добрый вечер"
        default: base = "Доброй ночи"
        }
        return name.isEmpty ? base : base + ", " + name
    }
}

/// Баннер приветствия: показывается при каждом входе в приложение.
struct GreetingOverlay: View {
    @EnvironmentObject var model: AppModel
    @State private var visible = false
    @State private var text = ""

    var body: some View {
        VStack {
            if visible {
                Text(text)
                    .font(.title3.weight(.bold))
                    .foregroundStyle(Color.white)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 22)
                    .padding(.vertical, 14)
                    .background(
                        Capsule().fill(LinearGradient(colors: [Lavender.mid, Lavender.deep],
                                                      startPoint: .leading, endPoint: .trailing))
                    )
                    .shadow(color: Lavender.deep.opacity(0.35), radius: 12, y: 6)
                    .padding(.top, 10)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
            Spacer()
        }
        .padding(.horizontal, 16)
        .allowsHitTesting(false)
        .onChange(of: model.greetingToken) { _, token in
            guard let token else { return }
            text = Greeting.text(for: Date(), name: model.data.userName)
            withAnimation(.spring(response: 0.5, dampingFraction: 0.75)) { visible = true }
            Task {
                try? await Task.sleep(nanoseconds: 2_800_000_000)
                if model.greetingToken == token {
                    withAnimation(.easeInOut(duration: 0.4)) { visible = false }
                }
            }
        }
    }
}

// MARK: - Ввод имени при первом входе

struct NameEntryView: View {
    @EnvironmentObject var model: AppModel
    @State private var name = ""
    @FocusState private var focused: Bool

    private var trimmed: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        VStack(spacing: 22) {
            Spacer()
            Image(systemName: "hand.wave.fill")
                .font(.system(size: 60))
                .foregroundStyle(Lavender.deep)
            Text("Как вас зовут?")
                .font(.largeTitle.bold())
            Text("Приложение будет здороваться с вами по имени.")
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            TextField("Ваше имя", text: $name)
                .textFieldStyle(.roundedBorder)
                .font(.title3)
                .focused($focused)
                .submitLabel(.done)
                .onSubmit { save() }
            Button { save() } label: {
                Text("Продолжить").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 8)
            }
            .buttonStyle(.borderedProminent)
            .disabled(trimmed.isEmpty)
            Spacer()
            Spacer()
        }
        .padding(28)
        .background(BackgroundView())
        .onAppear { focused = true }
    }

    private func save() {
        guard !trimmed.isEmpty else { return }
        model.setName(trimmed)
    }
}
