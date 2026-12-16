import de.looksgood.ani.Ani;
import de.looksgood.ani.easing.Easing;

// Processing 4.4's preprocessor rejects any call to a member named `to` ("Missing name near ...
// Ani.to("), while 4.2 accepts it. .java tabs skip the preprocessor, so every Ani.to(...) call in
// the .pde tabs goes through these wrappers instead.
public class OavpAni {
  public static Ani tween(Object target, float duration, String field, float end, Easing easing) {
    return Ani.to(target, duration, field, end, easing);
  }

  public static Ani tween(Object target, float duration, String field, float end, Easing easing, String callback) {
    return Ani.to(target, duration, field, end, easing, callback);
  }
}
