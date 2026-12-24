import { useCallback, useEffect, useRef, useState } from "react";
import type { RefObject } from "react";
import { useWindowDimensions } from "react-native";
import {
  KeyboardController,
  KeyboardEvents,
} from "react-native-keyboard-controller";
import type { WebView } from "react-native-webview";
import { buildBridgeEventScript, type SafeAreaInsets } from "@bb/mobile-bridge";
import { composerTray } from "../../../modules/composer-tray";

const DEFAULT_HEIGHT = 336;

export interface ComposerTrayState {
  isOpen: boolean;
  height: number;
  isUnderKeyboard: boolean;
}

export interface ComposerTrayController extends ComposerTrayState {
  isEnabled: boolean;
  onAction(action: "toggle" | "close"): void;
  close(): void;
  more(): void;
}

const CLOSED: ComposerTrayState = {
  isOpen: false,
  height: DEFAULT_HEIGHT,
  isUnderKeyboard: false,
};

export function useComposerTray(
  webViewRef: RefObject<WebView | null>,
  safeArea: SafeAreaInsets,
): ComposerTrayController {
  const isEnabled = composerTray?.isEnabled === true;
  const [state, setState] = useState(CLOSED);
  const stateRef = useRef(state);
  const safeAreaRef = useRef(safeArea);
  useEffect(() => {
    safeAreaRef.current = safeArea;
  }, [safeArea]);

  const setPageBottom = useCallback(
    (bottom: number) => {
      const safeArea = { ...safeAreaRef.current, bottom };
      webViewRef.current?.injectJavaScript(
        buildBridgeEventScript({ type: "safe-area", safeArea }),
      );
    },
    [webViewRef],
  );

  useEffect(() => {
    const isCovered = stateRef.current.isOpen || KeyboardController.isVisible();
    setPageBottom(isCovered && isEnabled ? 0 : safeArea.bottom);
  }, [isEnabled, safeArea, setPageBottom]);

  const update = useCallback(
    (next: ComposerTrayState) => {
      const changed = next.isOpen !== stateRef.current.isOpen;
      stateRef.current = next;
      setState(next);
      if (!changed) return;
      if (next.isOpen) setPageBottom(0);
      webViewRef.current?.injectJavaScript(
        `window.bb?.composerTray?.setOpen(${next.isOpen}); true;`,
      );
    },
    [setPageBottom, webViewRef],
  );

  const close = useCallback(() => {
    if (!stateRef.current.isOpen) return;
    update({ ...stateRef.current, isOpen: false, isUnderKeyboard: false });
    setPageBottom(safeAreaRef.current.bottom);
  }, [setPageBottom, update]);

  const onAction = useCallback(
    (action: "toggle" | "close") => {
      const { isOpen, height } = stateRef.current;
      if (!isEnabled || isOpen || action === "close") {
        if (isOpen) close();
        return;
      }
      const keyboard = KeyboardController.state().height;
      update({
        isOpen: true,
        height: keyboard > 0 ? keyboard : height,
        isUnderKeyboard: keyboard > 0,
      });
    },
    [close, isEnabled, update],
  );

  useEffect(() => {
    if (!isEnabled) return;
    const shown = KeyboardEvents.addListener("keyboardDidShow", (event) => {
      update({
        isOpen: false,
        height: event.height,
        isUnderKeyboard: stateRef.current.isOpen,
      });
    });
    const hiding = KeyboardEvents.addListener("keyboardWillHide", () => {
      if (!stateRef.current.isOpen) setPageBottom(safeAreaRef.current.bottom);
    });
    return () => {
      shown.remove();
      hiding.remove();
    };
  }, [isEnabled, setPageBottom, update]);

  const { width } = useWindowDimensions();
  useEffect(() => {
    close();
    stateRef.current = CLOSED;
    setState(CLOSED);
  }, [close, width]);

  const more = useCallback(() => {
    webViewRef.current?.injectJavaScript(
      "window.bb?.composerTray?.more(); true;",
    );
    close();
  }, [close, webViewRef]);

  return { ...state, isEnabled, onAction, close, more };
}
