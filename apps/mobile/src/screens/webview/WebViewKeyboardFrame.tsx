import { useEffect } from "react";
import type { ViewProps } from "react-native";
import {
  KeyboardController,
  useKeyboardHandler,
} from "react-native-keyboard-controller";
import Animated, {
  useAnimatedStyle,
  useSharedValue,
} from "react-native-reanimated";

export interface WebViewKeyboardFrameProps extends ViewProps {
  trayHeight?: number;
}

export function WebViewKeyboardFrame({
  style,
  trayHeight = 0,
  ...props
}: WebViewKeyboardFrameProps) {
  const keyboard = useSharedValue(KeyboardController.state().height);
  const tray = useSharedValue(trayHeight);
  useEffect(() => {
    tray.value = trayHeight;
  }, [tray, trayHeight]);

  useKeyboardHandler(
    {
      onStart: (event) => {
        "worklet";
        keyboard.value = event.height;
      },
      onEnd: (event) => {
        "worklet";
        keyboard.value = event.height;
      },
    },
    [],
  );

  const insetStyle = useAnimatedStyle(() => ({
    paddingBottom: Math.max(keyboard.value, tray.value),
  }));

  return <Animated.View {...props} style={[style, insetStyle]} />;
}
