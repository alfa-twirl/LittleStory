import SwiftUI

struct ParentGateView: View {
    var onSuccess: () -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var a = Int.random(in: 3...9)
    @State private var b = Int.random(in: 3...9)
    @State private var input = ""
    @State private var wrong = false

    private let keys: [LabeledOption] = [
        LabeledOption(id: "1", label: "1"), LabeledOption(id: "2", label: "2"), LabeledOption(id: "3", label: "3"),
        LabeledOption(id: "4", label: "4"), LabeledOption(id: "5", label: "5"), LabeledOption(id: "6", label: "6"),
        LabeledOption(id: "7", label: "7"), LabeledOption(id: "8", label: "8"), LabeledOption(id: "9", label: "9"),
        LabeledOption(id: "blank", label: ""), LabeledOption(id: "0", label: "0"), LabeledOption(id: "del", label: "删")
    ]

    var body: some View {
        VStack(spacing: 14) {
            Spacer()
            Text("请家长验证")
                .font(.system(size: 20, weight: .heavy, design: .rounded))
                .foregroundStyle(Theme.ink)
            Text("回答正确后才能继续")
                .font(.system(size: 13, design: .rounded))
                .foregroundStyle(Theme.ink2)
            Text("\(a) + \(b) = ?")
                .font(.system(size: 28, weight: .heavy, design: .rounded))
                .foregroundStyle(Theme.ink)
                .padding(.top, 4)
            Text(input.isEmpty ? " " : input)
                .font(.system(size: 26, weight: .heavy, design: .rounded))
                .foregroundStyle(Theme.ink)
                .frame(width: 150, height: 50)
                .background(RoundedRectangle(cornerRadius: 14).fill(Color.white))
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(wrong ? Theme.redDeep : Theme.line, lineWidth: 2))
                .offset(x: wrong ? 4 : 0)
                .animation(.default, value: wrong)
            LazyVGrid(columns: Array(repeating: GridItem(.fixed(64), spacing: 10), count: 3), spacing: 10) {
                ForEach(keys) { key in
                    Button {
                        tap(key.id)
                    } label: {
                        Text(key.label)
                            .font(.system(size: 18, weight: .bold, design: .rounded))
                            .foregroundStyle(Theme.ink)
                            .frame(width: 64, height: 46)
                            .background(RoundedRectangle(cornerRadius: 14).fill(Color.white))
                            .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.line, lineWidth: 1.5))
                            .opacity(key.id == "blank" ? 0 : 1)
                    }
                    .buttonStyle(.plain)
                    .disabled(key.id == "blank")
                }
            }
            Button("返回，不验证了") { dismiss() }
                .font(.system(size: 13, design: .rounded))
                .foregroundStyle(Theme.ink2)
                .padding(.top, 6)
            Spacer()
        }
        .padding(28)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.cream.ignoresSafeArea())
        .onAppear {
            a = Int.random(in: 3...9)
            b = Int.random(in: 3...9)
        }
    }

    private func tap(_ key: String) {
        if key == "blank" { return }
        if key == "del" {
            input = String(input.dropLast())
            return
        }
        guard input.count < 2 else { return }
        input += key
        let answer = a + b
        if let value = Int(input) {
            if value == answer {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { onSuccess() }
            } else if input.count >= String(answer).count {
                wrong = true
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                    wrong = false
                    input = ""
                }
            }
        }
    }
}
