import SwiftUI

struct WheelCanvas: View {
    let options: [WheelOption]
    let rotation: Double
    let themeHex: String

    var body: some View {
        GeometryReader { proxy in
            let size = min(proxy.size.width, proxy.size.height)
            let count = max(options.count, 1)
            let slice = 360.0 / Double(count)

            ZStack {
                Canvas { context, canvasSize in
                    let rect = CGRect(origin: .zero, size: canvasSize)
                        .insetBy(dx: 8, dy: 8)
                    let center = CGPoint(x: rect.midX, y: rect.midY)
                    let radius = min(rect.width, rect.height) / 2
                    let base = Color(hex: themeHex)

                    for index in 0..<count {
                        var path = Path()
                        path.move(to: center)
                        path.addArc(
                            center: center,
                            radius: radius,
                            startAngle: .degrees(Double(index) * slice - 90),
                            endAngle: .degrees(Double(index + 1) * slice - 90),
                            clockwise: false
                        )
                        path.closeSubpath()
                        let opacity = index.isMultiple(of: 2) ? 0.84 : 0.58
                        context.fill(path, with: .color(base.opacity(opacity)))
                    }

                    context.stroke(
                        Path(ellipseIn: rect),
                        with: .color(.white.opacity(0.82)),
                        lineWidth: 7
                    )
                }
                .rotationEffect(.degrees(rotation))
                .shadow(color: .black.opacity(0.16), radius: 18, y: 10)

                ZStack {
                    ForEach(Array(options.prefix(10).enumerated()), id: \.element.id) { index, option in
                        let radians = (Double(index) * slice + slice / 2 - 90) * .pi / 180
                        let radius = size * 0.31
                        Text(label(for: option.title))
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                            .allowsTightening(true)
                            .minimumScaleFactor(0.72)
                            .frame(width: min(76, max(48, size * 0.2)), height: 22)
                            .background(.black.opacity(0.12), in: Capsule())
                            .position(
                                x: size / 2 + cos(radians) * radius,
                                y: size / 2 + sin(radians) * radius
                            )
                            .rotationEffect(.degrees(-rotation))
                    }
                }
                .frame(width: size, height: size)
                .rotationEffect(.degrees(rotation))
                .allowsHitTesting(false)

                VStack(spacing: 8) {
                    Image(systemName: "fork.knife")
                        .font(.largeTitle.weight(.bold))
                    Text(options.isEmpty ? "待添加" : "\(options.count) 选项")
                        .font(.headline)
                }
                .foregroundStyle(.white)
                .padding(24)
                .background(.black.opacity(0.18), in: Circle())

                VStack {
                    Triangle()
                        .fill(Color.sgjInk)
                        .frame(width: 24, height: 22)
                        .shadow(color: .black.opacity(0.12), radius: 5, y: 2)
                    Spacer()
                }
                .padding(.top, 2)
            }
            .frame(width: size, height: size)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("食物随机转盘")
    }

    private func label(for title: String) -> String {
        title.count > 4 ? "\(title.prefix(4))…" : title
    }
}

struct Triangle: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.midX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.closeSubpath()
        return path
    }
}
