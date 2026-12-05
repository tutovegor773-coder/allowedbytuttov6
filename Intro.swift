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

/// Короткая (около 2 секунд) заставка: тёмный фон, знак «S» вылетает пружиной, по нему пробегает блик,
/// ниже раскрывается слово «Schedule», затем всё плавно уходит. Касание — пропустить.
struct IntroView: View {
    let playSound: Bool
    let onFinish: () -> Void

    @State private var bgOn = false
    @State private var markIn = false
    @State private var glow = false
    @State private var sweep = false
    @State private var textIn = false
    @State private var out = false
    @State private var done = false

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(red: 0.07, green: 0.05, blue: 0.16), Color(red: 0.20, green: 0.13, blue: 0.40)],
                           startPoint: .top, endPoint: .bottom)
                .opacity(bgOn ? 1 : 0)
                .ignoresSafeArea()

            VStack(spacing: 24) {
                ZStack {
                    Circle()
                        .fill(Lavender.mid.opacity(0.55))
                        .frame(width: 190, height: 190)
                        .blur(radius: 40)
                        .scaleEffect(glow ? 1.25 : 0.6)
                        .opacity(markIn ? 1 : 0)
                    RoundedRectangle(cornerRadius: 26, style: .continuous)
                        .fill(LinearGradient(colors: [Lavender.soft, Lavender.mid, Lavender.deep],
                                             startPoint: .topLeading, endPoint: .bottomTrailing))
                        .frame(width: 104, height: 104)
                        .overlay(
                            Text("S")
                                .font(.system(size: 68, weight: .heavy, design: .rounded))
                                .foregroundStyle(Color.white)
                        )
                        .overlay(
                            Rectangle()
                                .fill(LinearGradient(colors: [Color.clear, Color.white.opacity(0.65), Color.clear],
                                                     startPoint: .leading, endPoint: .trailing))
                                .frame(width: 46)
                                .rotationEffect(.degrees(20))
                                .offset(x: sweep ? 120 : -120)
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
                        .scaleEffect(markIn ? 1 : 0.35)
                        .opacity(markIn ? 1 : 0)
                        .shadow(color: Lavender.deep.opacity(0.6), radius: 22, y: 8)
                }
                Text("Schedule")
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.white)
                    .tracking(textIn ? 2 : 14)
                    .opacity(textIn ? 1 : 0)
                    .offset(y: textIn ? 0 : 14)
            }
            .scaleEffect(out ? 1.12 : 1)
            .opacity(out ? 0 : 1)
        }
        .opacity(out ? 0 : 1)
        .contentShape(Rectangle())
        .onTapGesture { skip() }
        .task { await run() }
    }

    @MainActor
    private func run() async {
        if playSound { IntroSound.shared.play() }
        withAnimation(.easeOut(duration: 0.3)) { bgOn = true }
        try? await Task.sleep(nanoseconds: 150_000_000)
        withAnimation(.spring(response: 0.5, dampingFraction: 0.66)) { markIn = true }
        withAnimation(.easeInOut(duration: 1.2)) { glow = true }
        try? await Task.sleep(nanoseconds: 400_000_000)
        withAnimation(.easeInOut(duration: 0.55)) { sweep = true }
        try? await Task.sleep(nanoseconds: 150_000_000)
        withAnimation(.easeOut(duration: 0.5)) { textIn = true }
        try? await Task.sleep(nanoseconds: 1_000_000_000)
        guard !done else { return }
        withAnimation(.easeIn(duration: 0.35)) { out = true }
        try? await Task.sleep(nanoseconds: 380_000_000)
        guard !done else { return }
        done = true
        onFinish()
    }

    private func skip() {
        guard !done else { return }
        done = true
        IntroSound.shared.fadeOut()
        withAnimation(.easeOut(duration: 0.25)) { out = true }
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
