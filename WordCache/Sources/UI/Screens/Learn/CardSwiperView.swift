import SwiftUI

struct CardSwiperView<Content: Identifiable, ContentView: View>: View {

    enum SwipeDirection {
        case left, right, top, bottom
    }

    private struct CardView: View {

        @State private var offset = CGSize.zero
        @State private var overlayColor: Color = .clear
        @State private var isRemoved = false
        @State private var activeCardIndex: Int?

        private let index: Int
        private let onCardSwiped: ((SwipeDirection) -> Void)?
        private let onCardDragged: ((SwipeDirection, Int, CGSize) -> Void)? // New callback
        private let content: () -> ContentView
        private let initialOffsetY: CGFloat
        private let initialRotationAngle: Double
        private let zIndex: Double


        init(index: Int,
             onCardSwiped: ((SwipeDirection) -> Void)? = nil,
             onCardDragged: ((SwipeDirection, Int, CGSize) -> Void)? = nil,
             @ViewBuilder content: @escaping () -> ContentView,
             initialOffsetY: CGFloat,
             initialRotationAngle: Double,
             zIndex: Double) {
            self.index = index
            self.onCardSwiped = onCardSwiped
            self.onCardDragged = onCardDragged
            self.content = content
            self.initialOffsetY = initialOffsetY
            self.initialRotationAngle = initialRotationAngle
            self.zIndex = zIndex
            self.offset = offset
            self.overlayColor = overlayColor
            self.isRemoved = isRemoved
            self.activeCardIndex = activeCardIndex
        }

        var body: some View {
            ZStack {
                self.content()
                    .frame(width: 320, height: 420)
                    .offset(x: self.offset.width * 1, y: self.offset.height * 0.4)
                    .rotationEffect(.degrees(Double(self.offset.width / 40)))
                    .zIndex(self.zIndex)

                Rectangle()
                    .foregroundColor(self.overlayColor)
                    .opacity(self.isRemoved ? 0 : (self.activeCardIndex == self.index ? 1 : 0))
                    .frame(width: 320, height: 420)
                    .cornerRadius(10)
                    .blendMode(.overlay)
            }
            .gesture(
                DragGesture()
                    .onChanged { gesture in
                        self.offset = gesture.translation
                        self.activeCardIndex = self.index

                        withAnimation {
                            self.handleCardDragging(self.offset) // Handle card dragging
                        }
                    }
                    .onEnded { gesture in
                        withAnimation {
                            self.handleSwipe(offsetWidth: self.offset.width, offsetHeight: self.offset.height)
                        }
                    }
            )
            .opacity(self.isRemoved ? 0 : 1)
        }

        func handleCardDragging(_ offset: CGSize) {
            var swipeDirection: SwipeDirection = .left

            switch (offset.width, offset.height) {
            case (-500...(-150), _):
                swipeDirection = .left
            case (150...500, _):
                swipeDirection = .right
            case (_, -500...(-150)):
                swipeDirection = .top
            case (_, 150...500):
                swipeDirection = .bottom
            default:
                break
            }

            self.onCardDragged?(swipeDirection, self.index, offset) // Trigger the new callback
        }

        func handleSwipe(offsetWidth: CGFloat, offsetHeight: CGFloat) {
            var swipeDirection: SwipeDirection = .left

            switch (offsetWidth, offsetHeight) {
            case (-500...(-150), _):
                swipeDirection = .left
                self.offset = CGSize(width: -500, height: 0)
                self.isRemoved = true
                self.onCardSwiped?(swipeDirection)
            case (150...500, _):
                swipeDirection = .right
                self.offset = CGSize(width: 500, height: 0)
                self.isRemoved = true
                self.onCardSwiped?(swipeDirection)
            case (_, -500...(-150)):
                swipeDirection = .top
                self.offset = CGSize(width: 0, height: -500)
                self.isRemoved = true
                self.onCardSwiped?(swipeDirection)
            case (_, 150...500):
                swipeDirection = .bottom
                self.offset = CGSize(width: 0, height: 500)
                self.isRemoved = true
                self.onCardSwiped?(swipeDirection)
            default:
                self.offset = .zero
                self.overlayColor = .clear // If not completely removed, change overlay color to clear
            }
        }
    }


    private let cards: [Content]

    private let viewProvider: (Content) -> ContentView

    private let onCardSwiped: ((SwipeDirection, Content) -> Void)?

    private let onCardDragged: ((SwipeDirection, Content, CGSize) -> Void)? // New callback

    private let initialOffsetY: CGFloat

    private let initialRotationAngle: Double

    init(
        cards: [Content],
        @ViewBuilder viewProvider: @escaping (Content) -> ContentView,
        onCardSwiped: ((SwipeDirection, Content) -> Void)? = nil,
        onCardDragged: ((SwipeDirection, Content, CGSize) -> Void)? = nil, // Initialize new callback
        initialOffsetY: CGFloat = 5,
        initialRotationAngle: Double = 0.5
    ) {
        self.cards = cards
        self.viewProvider = viewProvider
        self.onCardSwiped = onCardSwiped
        self.onCardDragged = onCardDragged // Set the new callback
        self.initialOffsetY = initialOffsetY
        self.initialRotationAngle = initialRotationAngle
    }
    
    var body: some View {
        ZStack {
            ForEach(Array(zip(self.cards.indices, self.cards)), id: \.1.id) { index, card in
                CardView(
                    index: index,
                    onCardSwiped: { swipeDirection in
                        self.onCardSwiped?(swipeDirection, card)
                    },
                    onCardDragged: { direction, index, offset in // Pass the drag details to the callback
                        self.onCardDragged?(direction, card, offset)
                    },
                    content: {
                        self.viewProvider(card)
                    },
                    initialOffsetY: self.initialOffsetY,
                    initialRotationAngle: self.initialRotationAngle,
                    zIndex: Double(self.cards.count - index)
                )
                .id(card.id)
            }
        }
    }

}
