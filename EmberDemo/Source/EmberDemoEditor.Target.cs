using UnrealBuildTool;
public class EmberDemoEditorTarget : TargetRules {
 public EmberDemoEditorTarget(TargetInfo Target) : base(Target) {
  Type=TargetType.Editor;
  DefaultBuildSettings=BuildSettingsVersion.Latest;
  ExtraModuleNames.Add("EmberDemo");
 }
}
