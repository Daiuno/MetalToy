import MetalToyKit
import simd
import UIKit

final class MetalToyViewController: UIViewController {
    private var toyView: MetalToyView?

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black

        let toyView = MetalToyView(frame: view.bounds, glslSource: DemoShaders.image)
//        toyView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(toyView)
        self.toyView = toyView

        guard toyView.isShaderReady else {
            showFatal(toyView.lastCompileError ?? "Shader compile failed.\nRun: make libs-ios")
            return
        }

        let pan = UIPanGestureRecognizer(target: self, action: #selector(handlePan(_:)))
        toyView.addGestureRecognizer(pan)
        let tap = UITapGestureRecognizer(target: self, action: #selector(handleTap(_:)))
        toyView.addGestureRecognizer(tap)
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 5, execute: {
            self.toyView?.frame = CGRect(origin: .zero, size: .init(width: 300, height:225))
        })
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        toyView?.start()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        toyView?.pause()
    }

    private func mousePosition(for location: CGPoint) -> SIMD2<Float> {
        let height = max(toyView?.bounds.height ?? 1, 1)
        return SIMD2(Float(location.x), Float(height) - Float(location.y))
    }

    @objc private func handleTap(_ gesture: UITapGestureRecognizer) {
        guard gesture.state == .ended, let toyView else { return }
        let pos = mousePosition(for: gesture.location(in: toyView))
        toyView.mouse = SIMD4(pos.x, pos.y, -1, -1)
    }

    @objc private func handlePan(_ gesture: UIPanGestureRecognizer) {
        guard let toyView else { return }
        let pos = mousePosition(for: gesture.location(in: toyView))
        switch gesture.state {
        case .began:
            toyView.mouse = SIMD4(pos.x, pos.y, pos.x, pos.y)
        case .changed:
            let m = toyView.mouse
            toyView.mouse = SIMD4(pos.x, pos.y, m.z, m.w)
        case .ended, .cancelled:
            toyView.mouse = SIMD4(pos.x, pos.y, -1, -1)
        default:
            break
        }
    }

    private func showFatal(_ message: String) {
        let label = UILabel()
        label.text = message
        label.textColor = .white
        label.numberOfLines = 0
        label.textAlignment = .center
        label.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(label)
        NSLayoutConstraint.activate([
            label.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            label.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),
            label.centerYAnchor.constraint(equalTo: view.centerYAnchor),
        ])
    }
}
