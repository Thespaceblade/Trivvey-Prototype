//
//  ContentView.swift
//  Trivvey-Prototype
//
//  Created by Jason Charwin on 11/4/25.
//

import SwiftUI
import Foundation
import UIKit

struct Question: Codable, Identifiable, Equatable, Hashable {
    let id: UUID
    let question: String
    let options: [String]
    let correctIndex: Int
}

struct ContentView: View {
    @State private var questions: [Question] = []
    @State private var isLoading: Bool = false
    @State private var accent: Color = Color.purple
    @State private var animateBackground: Bool = false
    
    private struct RawQuestion: Decodable {
        let question: String
        let A: String
        let B: String
        let C: String
        let D: String
        let answer: String
    }

    var body: some View {
        NavigationStack {
            ZStack {
                // Gradient animated background
                LinearGradient(colors: [accent.opacity(0.25), Color.blue.opacity(0.25)], startPoint: .topLeading, endPoint: .bottomTrailing)
                    .overlay(
                        RadialGradient(colors: [accent.opacity(0.35), .clear], center: .topTrailing, startRadius: animateBackground ? 40 : 120, endRadius: animateBackground ? 280 : 420)
                            .blur(radius: 40)
                            .animation(.easeInOut(duration: 6).repeatForever(autoreverses: true), value: animateBackground)
                    )
                    .ignoresSafeArea()

                if isLoading {
                    VStack(spacing: 12) {
                        Image(systemName: "wand.and.stars")
                            .font(.system(size: 36, weight: .semibold))
                            .symbolRenderingMode(.hierarchical)
                            .foregroundStyle(accent)
                            .padding(.bottom, 2)
                        ProgressView()
                            .progressViewStyle(.circular)
                        Text("Loading questions…")
                            .font(.callout)
                            .foregroundStyle(.secondary)
                    }
                    .padding(20)
                    .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .shadow(color: .black.opacity(0.08), radius: 16, x: 0, y: 8)
                    .transition(.opacity.combined(with: .scale))
                } else if questions.isEmpty {
                    ContentUnavailableView {
                        Label("No Questions", systemImage: "questionmark.circle")
                            .symbolRenderingMode(.hierarchical)
                            .foregroundStyle(.secondary)
                    } description: {
                        Text("Add questions.json to the app bundle or check decoding.")
                    } actions: {
                        Button {
                            Task { await reloadQuestionsWithAnimation() }
                        } label: {
                            Label("Reload", systemImage: "arrow.clockwise")
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(accent)
                    }
                    .padding()
                    .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                    .shadow(color: .black.opacity(0.06), radius: 20, x: 0, y: 10)
                    .transition(.opacity)
                } else {
                    List(questions) { q in
                        NavigationLink(value: q) {
                            HStack(alignment: .top, spacing: 12) {
                                ZStack {
                                    Circle()
                                        .fill(accent.opacity(0.15))
                                        .frame(width: 36, height: 36)
                                    Image(systemName: "bolt.circle.fill")
                                        .symbolRenderingMode(.hierarchical)
                                        .foregroundStyle(accent)
                                }
                                VStack(alignment: .leading, spacing: 6) {
                                    Text(q.question)
                                        .font(.body)
                                        .fontWeight(.semibold)
                                        .foregroundColor(.primary)
                                        .lineLimit(3)
                                    HStack(spacing: 6) {
                                        Image(systemName: "list.bullet")
                                            .foregroundStyle(.secondary)
                                        Text("\(q.options.count) options")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                }
                            }
                            .padding(.vertical, 10)
                        }
                        .listRowBackground(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(.ultraThinMaterial)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                                        .strokeBorder(accent.opacity(0.08))
                                )
                        )
                        .listRowSeparator(.hidden)
                    }
                    .listStyle(.insetGrouped)
                    .scrollContentBackground(.hidden)
                    .tint(accent)
                    .navigationDestination(for: Question.self) { q in
                        QuestionView(question: q)
                    }
                    .transition(.opacity)
                }
            }
            .navigationTitle("Trivvey")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        let generator = UIImpactFeedbackGenerator(style: .light)
                        generator.impactOccurred()
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.8, blendDuration: 0.2)) {
                            questions.shuffle()
                        }
                    } label: {
                        Label("Shuffle", systemImage: "shuffle")
                            .labelStyle(.iconOnly)
                            .font(.title3.weight(.semibold))
                            .symbolRenderingMode(.hierarchical)
                    }
                    .disabled(questions.isEmpty)
                    .tint(accent)
                }
            }
            .refreshable {
                await reloadQuestionsWithAnimation()
            }
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarBackground(.ultraThinMaterial, for: .navigationBar)
            .toolbarColorScheme(.light, for: .navigationBar)
            .tint(accent)
        }
        .task { await initialLoad() }
        .onAppear { animateBackground = true }
    }

    private func loadQuestions() async {
        guard let url = Bundle.main.url(forResource: "questions", withExtension: "json") else { return }
        do {
            let data = try Data(contentsOf: url)
            let raw = try JSONDecoder().decode([RawQuestion].self, from: data)

            // Map RawQuestion -> Question
            let mapped: [Question] = raw.compactMap { rq in
                let options = [rq.A, rq.B, rq.C, rq.D]
                guard let idx = Self.indexForAnswerLetter(rq.answer) else { return nil }
                return Question(id: UUID(), question: rq.question, options: options, correctIndex: idx)
            }

            await MainActor.run { self.questions = mapped }
        } catch {
            #if DEBUG
            print("Failed to load questions.json: \(error)")
            #endif
        }
    }
    
    private static func indexForAnswerLetter(_ letter: String) -> Int? {
        switch letter.trimmingCharacters(in: .whitespacesAndNewlines).uppercased() {
        case "A": return 0
        case "B": return 1
        case "C": return 2
        case "D": return 3
        default: return nil
        }
    }

    private func initialLoad() async {
        await MainActor.run { withAnimation(.easeInOut(duration: 0.25)) { isLoading = true } }
        await loadQuestions()
        await MainActor.run { withAnimation(.easeInOut(duration: 0.25)) { isLoading = false } }
    }

    private func reloadQuestionsWithAnimation() async {
        await MainActor.run { withAnimation(.easeInOut(duration: 0.2)) { isLoading = true } }
        await loadQuestions()
        await MainActor.run { withAnimation(.easeInOut(duration: 0.2)) { isLoading = false } }
    }
}
#Preview {
    ContentView()
}
