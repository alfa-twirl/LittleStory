import SwiftUI
import SwiftData

/// 角色图鉴：Twirlywoos 一家六位角色（素材已获授权）
struct CharactersView: View {
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \StoryCharacter.sortIndex) private var characters: [StoryCharacter]

    private let columns = [
        GridItem(.flexible(), spacing: 10),
        GridItem(.flexible(), spacing: 10)
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: columns, spacing: 10) {
                    ForEach(characters) { c in
                        VStack(alignment: .leading, spacing: 4) {
                            FillImage(name: c.assetName)
                                .frame(height: 120)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                                .background(RoundedRectangle(cornerRadius: 12).fill(Color.white))
                            HStack(spacing: 6) {
                                Circle()
                                    .fill(Color(hexString: c.colorHex))
                                    .frame(width: 10, height: 10)
                                Text("\(c.name) · \(c.englishName)")
                                    .font(.system(size: 12, weight: .bold, design: .rounded))
                                    .foregroundStyle(Theme.ink)
                                    .lineLimit(1)
                            }
                            Text(c.traitText)
                                .font(.system(size: 11, design: .rounded))
                                .foregroundStyle(Theme.ink2)
                        }
                        .padding(8)
                        .background(RoundedRectangle(cornerRadius: 16).fill(Color.white))
                        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Theme.line, lineWidth: 1))
                    }
                }
                .padding(16)
            }
            .background(Theme.screen.ignoresSafeArea())
            .navigationTitle("Twirlywoos 一家")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { dismiss() }
                }
            }
        }
    }
}
