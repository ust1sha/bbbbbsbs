import 'dart:math' as math;

/// Spring-pendulum state for a single articulated calf limb.
class SpringLimb {
  SpringLimb({
    required this.stiffness,
    required this.damping,
  });

  double angle = 0;
  double vel = 0;
  final double stiffness;
  final double damping;

  void step(double targetAngle, double externalTorque, double dt) {
    final force = (targetAngle - angle) * stiffness + externalTorque;
    vel += force * dt;
    vel *= math.exp(-damping * dt);
    angle += vel * dt;

    // Soft clamp keeps limbs bouncy and adorable without hyper-extending.
    const maxAngle = 1.48;
    if (angle > maxAngle) {
      angle = maxAngle;
      vel *= -0.35;
    } else if (angle < -maxAngle) {
      angle = -maxAngle;
      vel *= -0.35;
    }
  }
}

enum ParticleType {
  heart,
  sparkle,
  dust,
}

class CalfParticle {
  CalfParticle({
    required this.type,
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.size,
    required this.alpha,
    required this.maxLife,
    required this.rot,
  });

  final ParticleType type;
  double x;
  double y;
  double vx;
  double vy;
  double size;
  double alpha;
  double life = 0;
  final double maxLife;
  final double rot;
}

/// Complete mutable physics and animation state for the 2D calf.
class CalfPhysicsState {
  // Viewport metrics
  double width = 400;
  double height = 800;
  double centerX = 200;
  double groundY = 520;
  double calfScale = 1.0;
  bool initializedPosition = false;

  // Position, velocity & acceleration
  double x = 200;
  double y = 520;
  double vx = 0;
  double vy = 0;
  double prevVx = 0;
  double prevVy = 0;
  double ax = 0;
  double ay = 0;

  // Squash & stretch
  double scaleX = 1.0;
  double scaleY = 1.0;
  double squashVel = 0;

  // Secondary plush motion
  double bodyTilt = 0;
  double bodyTiltVel = 0;
  double earBounce = 0;
  double earBounceVel = 0;
  double tuftSway = 0;
  double tuftSwayVel = 0;

  // Pose blends:
  // airBlend: 0 = seated neatly, 1 = lifted/running with dangling/kicking legs
  // runBlend: 0 = sit/drag, 1 = joyful "Бежит!" posture
  double airBlend = 0;
  double runBlend = 0;

  // Facial expressions
  double blinkTimer = 2.6;
  double blinkProgress = 0; // 0 = open, pi/2 = closed
  double happyTimer = 0;

  // 4 independent articulated limbs
  final SpringLimb leftArm = SpringLimb(stiffness: 120, damping: 9.5);
  final SpringLimb rightArm = SpringLimb(stiffness: 120, damping: 9.5);
  final SpringLimb leftLeg = SpringLimb(stiffness: 110, damping: 8.8);
  final SpringLimb rightLeg = SpringLimb(stiffness: 110, damping: 8.8);

  // Active decorative particles
  final List<CalfParticle> particles = [];
}
