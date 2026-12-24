import { useEffect } from "react";
import { StyleSheet } from "react-native";
import Animated, {
  Easing,
  useAnimatedStyle,
  useSharedValue,
  withTiming,
} from "react-native-reanimated";
import { ComposerTrayView } from "../../../modules/composer-tray";
import { toast } from "@/ui";
import type { ComposerTrayController } from "./useComposerTray";

const SLIDE = { duration: 250, easing: Easing.out(Easing.cubic) };

interface ComposerTrayProps {
  tray: ComposerTrayController;
  serverUrl: string;
  bottomInset: number;
  backgroundColor: string;
}

export function ComposerTray({
  tray,
  serverUrl,
  bottomInset,
  backgroundColor,
}: ComposerTrayProps) {
  const { isOpen, height, isUnderKeyboard } = tray;
  const offset = useSharedValue(1);

  useEffect(() => {
    const target = isOpen ? 0 : 1;
    offset.value = isUnderKeyboard ? target : withTiming(target, SLIDE);
  }, [isOpen, isUnderKeyboard, offset]);

  const slideStyle = useAnimatedStyle(() => ({
    transform: [{ translateY: offset.value * height }],
  }));

  if (!tray.isEnabled || ComposerTrayView === null) return null;
  return (
    <Animated.View
      pointerEvents={isOpen ? "auto" : "none"}
      accessibilityElementsHidden={!isOpen}
      style={[styles.tray, { height, backgroundColor }, slideStyle]}
    >
      <ComposerTrayView
        style={StyleSheet.absoluteFill}
        serverUrl={serverUrl}
        isOpen={isOpen}
        bottomInset={bottomInset}
        onMore={tray.more}
        onFailure={(event) =>
          toast.error("Could not attach", {
            description: event.nativeEvent.message,
          })
        }
      />
    </Animated.View>
  );
}

const styles = StyleSheet.create({
  tray: { position: "absolute", left: 0, right: 0, bottom: 0 },
});
