using UnrealBuildTool;
public class EmberDemo : ModuleRules {
 public EmberDemo(ReadOnlyTargetRules Target) : base(Target) {
  PCHUsage = PCHUsageMode.UseExplicitOrSharedPCHs;
  PublicDependencyModuleNames.AddRange(new string[]{"Core","CoreUObject","Engine","InputCore","ProceduralMeshComponent","UMG","Slate","SlateCore"});
 }
}