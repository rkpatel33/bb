import { View, type ViewProps } from "react-native";

export function WebViewKeyboardFrame({
  trayHeight: _trayHeight,
  ...props
}: ViewProps & { trayHeight?: number }) {
  return <View {...props} />;
}
