import { useEffect } from "react";
import { View, type ViewProps } from "react-native";
import {
  KeyboardController,
  useKeyboardHandler,
} from "react-native-keyboard-controller";
import Animated, {
  useAnimatedStyle,
  useSharedValue,
} from "react-native-reanimated";

import { composerTray } from "../../../modules/composer-tray";

export interface WebViewKeyboardFrameProps extends ViewProps {
  trayHeight?: number;
}

function TrayKeyboardFrame({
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

export function WebViewKeyboardFrame({
  trayHeight,
  ...props
}: WebViewKeyboardFrameProps) {
  return composerTray?.isEnabled === true ? (
    <TrayKeyboardFrame trayHeight={trayHeight} {...props} />
  ) : (
    <View {...props} />
  );
}
