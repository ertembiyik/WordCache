import Evaluations
import Foundation
import FoundationModels
import LearningKit
import TabularData
import Testing
@testable import ExamplesKit

@available(iOS 27, macOS 27, *)
private struct ExampleEvaluation: Evaluation {
    enum Outcome: String, Codable, CaseIterable {
        case shown
        case none
        case refusal
        case error
    }

    struct Result: Codable, Sendable {
        let outcome: Outcome
        let sentence: String?
        let seconds: Double
        let error: String?
    }

    struct Sample: SampleProtocol {
        let word: ExampleInput
        var input: String {
            "\(self.word.language) · \(self.word.term) · \(self.word.gloss)"
        }

        var expected: Result? {
            nil
        }
    }

    let dataset: ArrayLoader<Sample>

    func subject(from sample: Sample) async throws -> ModelSubject<Result> {
        let word = sample.word
        let generator = ExampleGenerator(code: word.language, term: word.term, gloss: word.gloss, glossCode: "en")
        let start = ContinuousClock.now
        let sentence: String?
        let outcome: Outcome
        let message: String?
        do {
            sentence = try await generator.generate()
            outcome = sentence == nil ? .none : .shown
            message = nil
        } catch {
            try Task.checkCancellation()
            sentence = nil
            switch error {
            case LanguageModelError.guardrailViolation, LanguageModelError.refusal: outcome = .refusal
            default: outcome = .error
            }
            message = String(describing: error)
        }
        let elapsed = start.duration(to: .now).components
        let seconds = Double(elapsed.seconds) + Double(elapsed.attoseconds) / 1e18
        return ModelSubject(value: Result(outcome: outcome, sentence: sentence, seconds: seconds, error: message))
    }

    private struct Metrics: EvaluatorProtocol {
        func metrics(subject: ModelSubject<Result>, input: Sample) async throws -> [Metric] {
            let result = subject.value
            let outcomes = Outcome.allCases.map { Metric($0.rawValue).scoring(result.outcome == $0 ? 1 : 0) }
            let contains = Metric("Contains word")
            let length = Metric("Characters")
            let timing = Metric("Seconds").scoring(result.seconds)
            guard let sentence = result.sentence else {
                return outcomes + [timing, contains.ignore(), length.ignore()]
            }
            let match = input.word.matcher.containsWord(in: sentence)
            return outcomes + [timing, match ? contains.passing() : contains.failing(), length.scoring(Double(sentence.count))]
        }
    }

    var evaluators: Evaluators {
        Metrics()
    }

    func aggregateMetrics(using aggregator: inout MetricsAggregator) {
        for name in Outcome.allCases.map(\.rawValue) + ["Contains word", "Characters", "Seconds"] {
            aggregator.computeMean(of: Metric(name))
        }
    }
}

@Suite(.serialized, .timeLimit(.minutes(30)))
struct ExampleEvaluationTests {
    @available(iOS 27, macOS 27, *)
    @Test(.enabled(if: ExampleQueue.isAvailable), arguments: ["fresh", "original"])
    func evaluate(_ name: String) async throws {
        let words = try ExampleInput.load(name)
        let evaluation = ExampleEvaluation(dataset: ArrayLoader(samples: words.map { ExampleEvaluation.Sample(word: $0) }))
        let result = try await evaluation.run(info: ["dataset": name])
        Attachment.record(try result.detailed.csvRepresentation(), named: "\(name).csv")
        #expect(!result.errors.hasFailures)
        #expect(result.aggregateValue(.mean(of: Metric("error"))) == 0)
        #expect(result.aggregateValue(.mean(of: Metric("shown"))) > 0)
        #expect(result.aggregateValue(.mean(of: Metric("Contains word"))) == 1)
    }
}
