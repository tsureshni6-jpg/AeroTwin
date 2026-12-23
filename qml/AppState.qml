pragma Singleton
import QtQuick

QtObject {
    id: state

    // Navigation & Global UI state
    property int currentPage: 0
    property string selectedCase: "Kovasznay"   // "Kovasznay" or "Cylinder"
    property bool tourActive: false
    property int tourStep: 0

    // Flow Visualization state
    property string flowFieldMode: "Velocity u, v"  // "Velocity u, v" | "Pressure p" | "Streamlines"
    property bool streamlinesOverlay: true

    // Probe / Synced Crosshair normalized domain coordinates (0..1 inside plot)
    property real probeNormX: 0.56
    property real probeNormY: 0.44

    // Voice / Assistant header state
    property bool voiceOn: true
    property string voiceGender: "Female"
    property real voiceSpeed: 1.0
    property bool assistantSpeaking: true
    property bool welcomeShown: false

    readonly property bool isCylinder: selectedCase === "Cylinder"

    // Case-specific metadata & metrics
    readonly property string equationText: isCylinder
        ? "∇·u = 0, (u·∇)u + ∇p - (1/Re)∇²u = 0"
        : "∇·u = 0, (u·∇)u + ∇p - ν∇²u = 0"

    readonly property string benchmarkName: isCylinder
        ? "2D Cylinder Wake (Re=100)"
        : "Kovasznay Analytical (1948)"

    readonly property string geometryText: isCylinder
        ? "2D Domain [-1.0, 4.0], r=0.05"
        : "2D Channel [-0.5, 1.0]"

    readonly property string reynoldsText: isCylinder ? "Re = 100.0" : "Re = 40.0"
    readonly property string checkpointText: isCylinder ? "cylinder_pinn_re100.pt" : "kovasnay_pinn_re40.pt"
    readonly property string networkSizeText: isCylinder ? "10 × 96 (tanh) · 84.2k" : "8 × 64 (tanh) · 29.3k"
    readonly property string epochsText: isCylinder ? "80,000 Adam + 18.5k L-BFGS" : "50,000 Adam + 12.4k L-BFGS"
    readonly property string collocationText: isCylinder ? "24,576 interior · 2,048 BC" : "16,384 interior · 1,024 BC"

    readonly property string rmseValue: isCylinder ? "4.87e-03" : "1.42e-03"
    readonly property string relL2Value: isCylinder ? "1.24%" : "0.38%"
    readonly property string residualValue: isCylinder ? "8.91e-05" : "2.15e-05"
    readonly property string boundaryValue: isCylinder ? "1.95e-03" : "6.40e-04"

    readonly property string momentumResidual: isCylinder ? "6.42e-05" : "1.68e-05"
    readonly property string continuityResidual: isCylinder ? "2.49e-05" : "4.70e-06"
    readonly property string bcInlet: isCylinder ? "7.20e-04" : "4.10e-04"
    readonly property string bcWall: isCylinder ? "1.95e-03" : "2.30e-04"
    readonly property string bcOutlet: isCylinder ? "9.80e-04" : "6.40e-04"

    // Domain bounds
    readonly property real domainXMin: isCylinder ? -1.0 : -0.50
    readonly property real domainXMax: isCylinder ? 4.0 : 1.00
    readonly property real domainYMin: isCylinder ? -1.0 : -0.50
    readonly property real domainYMax: isCylinder ? 1.0 : 1.50

    // Compute analytical / surrogate field sample at normalized (nx, ny)
    function sampleField(nx, ny) {
        var cx = Math.max(0.0, Math.min(1.0, nx))
        var cy = Math.max(0.0, Math.min(1.0, ny))
        var x = domainXMin + cx * (domainXMax - domainXMin)
        var y = domainYMin + (1.0 - cy) * (domainYMax - domainYMin)

        if (!isCylinder) {
            // Kovasznay exact analytical solution at Re = 40
            var re = 40.0
            var lam = re / 2.0 - Math.sqrt((re * re) / 4.0 + 4.0 * Math.PI * Math.PI)
            var u = 1.0 - Math.exp(lam * x) * Math.cos(2.0 * Math.PI * y)
            var v = (lam / (2.0 * Math.PI)) * Math.exp(lam * x) * Math.sin(2.0 * Math.PI * y)
            var p = 0.5 * (1.0 - Math.exp(2.0 * lam * x))
            var mag = Math.sqrt(u * u + v * v)
            // Small smooth PINN approximation perturbation
            var err = 0.0022 + 0.0038 * Math.exp(-1.8 * (x + 0.5)) * (0.6 + 0.4 * Math.cos(2.0 * Math.PI * y))
            var pred = Math.max(0.0, mag - err * 0.65)
            return {
                x: x, y: y, u: u, v: v, p: p,
                mag: mag, pred: pred, err: err
            }
        } else {
            // 2D Cylinder flow placeholder surrogate (cylinder centered at x=0, y=0, r=0.35 in visual coords)
            var cylX = 0.25
            var cylY = 0.0
            var rCyl = 0.32
            var dx = x - cylX
            var dy = y - cylY
            var r2 = dx * dx + dy * dy
            var r = Math.sqrt(r2)
            if (r < rCyl) {
                return { x: x, y: y, u: 0.0, v: 0.0, p: 0.0, mag: 0.0, pred: 0.0, err: 0.0 }
            }
            var factor = (rCyl * rCyl) / Math.max(r2, rCyl * rCyl)
            var uC = 1.25 * (1.0 - factor * (dx * dx - dy * dy) / r2)
            var vC = -1.25 * factor * (2.0 * dx * dy) / r2
            // Wake shedding modulation downstream
            if (dx > 0) {
                var wake = Math.exp(-dy * dy * 4.5) * Math.exp(-dx * 0.45)
                uC -= 0.72 * wake
                vC += 0.28 * wake * Math.sin(3.5 * dx)
            }
            var magC = Math.sqrt(uC * uC + vC * vC)
            var pC = 0.5 * (1.0 - magC * magC)
            var errC = 0.002 + 0.016 * Math.exp(-Math.pow((r - rCyl) * 2.4, 2)) + (dx > 0 ? 0.004 * Math.exp(-dy * dy * 3.0) : 0.0)
            var predC = Math.max(0.0, magC - errC * 0.5)
            return {
                x: x, y: y, u: uC, v: vC, p: pC,
                mag: magC, pred: predC, err: errC
            }
        }
    }
}
