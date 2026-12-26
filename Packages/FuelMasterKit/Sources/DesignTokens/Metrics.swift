import CoreGraphics

/// Spacing and sizes the screens share, so one change keeps them in step.
public enum Metrics {
    /// The side margin of every full-width screen: lists, Buscar, the detail, onboarding.
    public static let screenMargin: CGFloat = 20
    /// Signs and plates stand a little wider than the text around them.
    public static let signMargin: CGFloat = 16
    public static let signCorners: CGFloat = 30
    public static let plateCorners: CGFloat = 26
    /// Between our own glass panel and the edges of the screen.
    public static let panelMargin: CGFloat = 14
    /// Between the sections of a page (the detail's price, chart and other fuels; onboarding).
    public static let sectionSpacing: CGFloat = 32
    /// How far an empty or failed state sits below the screen's header.
    public static let emptyStateTop: CGFloat = 60
    /// Board digits in a station row ("1,85⁹").
    public static let rowPrice: CGFloat = 26
}
