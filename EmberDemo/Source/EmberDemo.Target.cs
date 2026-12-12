using UnrealBuildTool;
public class EmberDemoTarget : TargetRules {
 public EmberDemoTarget(TargetInfo Target) : base(Target) {
  Type=TargetType.Game;
  DefaultBuildSettings=BuildSettingsVersion.Latest;
  ExtraModuleNames.Add("EmberDemo");
 }
}
