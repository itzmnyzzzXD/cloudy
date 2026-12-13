//! Small, allocation-free input math shared with the native iPad app.
//! UIKit, SwiftUI and WebKit remain native Swift frameworks.

#[repr(C)]
#[derive(Clone, Copy, Debug, Default, PartialEq)]
pub struct CloudyDelta {
    pub dx: f64,
    pub dy: f64,
}

fn finite_or_zero(value: f64) -> f64 {
    if value.is_finite() {
        value
    } else {
        0.0
    }
}

/// Sanitizes and transforms relative mouse movement.
///
/// - Non-finite values become zero.
/// - Input deltas are bounded to avoid accidental jumps.
/// - Sensitivity and acceleration are clamped to the app's supported ranges.
#[no_mangle]
pub extern "C" fn cloudy_transform_delta(
    dx: f64,
    dy: f64,
    sensitivity: f64,
    acceleration: f64,
) -> CloudyDelta {
    let raw_x = finite_or_zero(dx).clamp(-250.0, 250.0);
    let raw_y = finite_or_zero(dy).clamp(-250.0, 250.0);
    let sensitivity = finite_or_zero(sensitivity).clamp(0.25, 2.5);
    let acceleration = finite_or_zero(acceleration).clamp(0.0, 1.0);

    // A bounded gain based on the size of this native pointer sample.
    // This is input shaping, not a claim of improved network or stream FPS.
    let peak = raw_x.abs().max(raw_y.abs());
    let acceleration_gain = 1.0 + acceleration * (peak / 45.0).clamp(0.0, 1.5);
    let gain = sensitivity * acceleration_gain;

    CloudyDelta {
        dx: (raw_x * gain).clamp(-500.0, 500.0),
        dy: (raw_y * gain).clamp(-500.0, 500.0),
    }
}

/// Normalizes scroll input, optionally reversing its direction.
#[no_mangle]
pub extern "C" fn cloudy_normalize_scroll(delta: f64, inverted: i32) -> f64 {
    let safe_delta = finite_or_zero(delta).clamp(-2_000.0, 2_000.0);
    if inverted != 0 {
        -safe_delta
    } else {
        safe_delta
    }
}

/// Exposes a small ABI version for diagnostics.
#[no_mangle]
pub extern "C" fn cloudy_core_abi_version() -> u32 {
    1
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn sensitivity_is_applied() {
        let out = cloudy_transform_delta(10.0, -4.0, 2.0, 0.0);
        assert_eq!(
            out,
            CloudyDelta {
                dx: 20.0,
                dy: -8.0
            }
        );
    }

    #[test]
    fn non_finite_values_are_safely_zeroed() {
        let out = cloudy_transform_delta(f64::NAN, f64::INFINITY, 1.0, 0.0);
        assert_eq!(out, CloudyDelta::default());
    }

    #[test]
    fn deltas_are_bounded() {
        let out = cloudy_transform_delta(10_000.0, -10_000.0, 2.5, 1.0);
        assert!(out.dx <= 500.0);
        assert!(out.dx >= -500.0);
        assert!(out.dy <= 500.0);
        assert!(out.dy >= -500.0);
    }

    #[test]
    fn acceleration_is_bounded_and_deterministic() {
        let plain = cloudy_transform_delta(45.0, 0.0, 1.0, 0.0);
        let accelerated = cloudy_transform_delta(45.0, 0.0, 1.0, 1.0);
        assert_eq!(plain.dx, 45.0);
        assert_eq!(accelerated.dx, 90.0);
    }

    #[test]
    fn scroll_inversion_works() {
        assert_eq!(cloudy_normalize_scroll(12.5, 0), 12.5);
        assert_eq!(cloudy_normalize_scroll(12.5, 1), -12.5);
    }

    #[test]
    fn scroll_values_are_bounded() {
        assert_eq!(cloudy_normalize_scroll(99_999.0, 0), 2_000.0);
    }

    #[test]
    fn abi_version_is_stable() {
        assert_eq!(cloudy_core_abi_version(), 1);
    }
}
