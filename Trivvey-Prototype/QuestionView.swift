//
//  QuestionView.swift
//  Trivvey-Prototype
//
//  Created by Jason Charwin on 11/10/25.
//

import SwiftUI

// MARK: - Question Detail Screen
struct QuestionView: View {
    let question: Question
    @State private var selectedIndex: Int? = nil

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(question.question)
                    .font(.title2.bold())

                VStack(spacing: 10) {
                    ForEach(Array(question.options.enumerated()), id: \.offset) { idx, option in
                        Button {
                            if selectedIndex == nil { selectedIndex = idx }
                        } label: {
                            HStack(alignment: .center) {
                                Text(option)
                                    .multilineTextAlignment(.leading)
                                Spacer()
                                if let selectedIndex, selectedIndex == idx {
                                    Image(systemName: idx == question.correctIndex ? "checkmark.circle.fill" : "xmark.circle.fill")
                                        .foregroundStyle(idx == question.correctIndex ? .green : .red)
                                }
                            }
                            .padding()
                            .background(backgroundColor(for: idx))
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .strokeBorder(borderColor(for: idx), lineWidth: 1)
                            )
                        }
                        .buttonStyle(.plain)
                        .disabled(selectedIndex != nil)
                    }
                }

                if selectedIndex != nil {
                    Text(feedbackText)
                        .font(.headline)
                        .foregroundStyle(feedbackColor)
                        .padding(.top, 6)
                }
            }
            .padding()
        }
        .navigationTitle("Question")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var feedbackText: String {
        guard let selectedIndex else { return "" }
        return selectedIndex == question.correctIndex ? "Correct!" : "Not quite."
    }

    private var feedbackColor: Color {
        guard let selectedIndex else { return .primary }
        return selectedIndex == question.correctIndex ? .green : .red
    }

    private func backgroundColor(for idx: Int) -> Color {
        guard let selectedIndex else { return Color(.secondarySystemBackground) }
        if idx == question.correctIndex { return Color.green.opacity(0.2) }
        if idx == selectedIndex { return Color.red.opacity(0.2) }
        return Color(.secondarySystemBackground)
    }

    private func borderColor(for idx: Int) -> Color {
        guard let selectedIndex else { return Color.white.opacity(0.15) }
        if idx == question.correctIndex { return .green }
        if idx == selectedIndex { return .red }
        return Color.white.opacity(0.15)
    }
}

#Preview {
    let sampleQuestion = Question(
        id: UUID(),
        question: "What is the capital of France?",
        options: ["Paris", "London", "Berlin", "Madrid"],
        correctIndex: 0
    )
    return NavigationStack {
        QuestionView(question: sampleQuestion)
    }
}
