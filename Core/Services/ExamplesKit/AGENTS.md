# ExamplesKit

**Purpose** — Write one example in the learned language on the device, then translate it with installed languages.
**Tier** — Services, nonisolated. Available on iPhone, iPad and Mac.
**Entry points** — `Container.exampleQueue` owns the process queue. `ExampleGenerator` checks five candidates with `WordMatcher` and the system language model.

## Rules

- Observe committed additions through LearningKit's `Vocabulary`. On activation take at most five eligible words, newest first. Disabling generation or entering the background cancels work. Wait for cancellation before starting another session.
- Run every matching candidate through a fresh teacher session, in order, at temperature zero. Keep the first acceptance only if the whole pass completes. Never substitute a synonym or an unchecked candidate.
- No generation when the model or learned language is unavailable. A missed attempt can retry once after model recovery. Saved examples and removals sync, attempts stay on the device.
- The two TSV datasets contain words and glosses only. Run the ExamplesKit scheme on a Mac with Apple Intelligence for the live evaluation. Review the outputs for sense and grammar separately from the code metrics.
