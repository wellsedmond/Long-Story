#pragma once

#include "CoreMinimal.h"
#include "GameFramework/Actor.h"
#include "GameFramework/SaveGame.h"
#include "MascotQuest.generated.h"

class ACameraActor;
class ACharacter;
class UBoxComponent;
class UProceduralMeshComponent;

UENUM(BlueprintType)
enum class EMascotQuestState : uint8
{
 Idle, HitReaction, Unmasking, Revealed, Dialogue, QuestAvailable, QuestAccepted, QuestCompleted
};

UCLASS()
class EMBERDEMO_API UMascotSave : public USaveGame
{
 GENERATED_BODY()
public:
 UPROPERTY(SaveGame) bool bRevealed = false;
 UPROPERTY(SaveGame) bool bAccepted = false;
 UPROPERTY(SaveGame) bool bCompleted = false;
};

UCLASS(Blueprintable)
class EMBERDEMO_API AMascotQuest : public AActor
{
 GENERATED_BODY()
public:
 AMascotQuest();
 virtual void BeginPlay() override;
 virtual void Tick(float DeltaSeconds) override;
 virtual void EndPlay(const EEndPlayReason::Type Reason) override;

 UPROPERTY(EditAnywhere, Category="Quest") FText QuestTitle;
 UPROPERTY(EditAnywhere, Category="Quest") FText Objective;
 UPROPERTY(EditAnywhere, Category="Quest") FText Opening;
 UPROPERTY(EditAnywhere, Category="Quest") TArray<FText> Answers;
 UPROPERTY(VisibleAnywhere, BlueprintReadOnly, Category="Quest") EMascotQuestState State = EMascotQuestState::Idle;
 UPROPERTY(VisibleAnywhere, BlueprintReadOnly, Category="Quest") bool bAccepted = false;
 UPROPERTY(VisibleAnywhere, BlueprintReadOnly, Category="Quest") bool bCompleted = false;

 void InstallPart(int32 Index, UProceduralMeshComponent* Part);
 bool TryKick(ACharacter* Player);
 bool TryTalk(ACharacter* Player);
 bool LocksInput() const;
 bool IsDialogue() const { return State == EMascotQuestState::Dialogue; }
 void Answer(int32 Choice);
 bool IsInRange(ACharacter* Player, double Range) const;
 UFUNCTION(BlueprintCallable, Category="Quest") void CompleteQuest();

private:
 UPROPERTY() TObjectPtr<UBoxComponent> Barrier;
 UPROPERTY() TArray<TObjectPtr<UProceduralMeshComponent>> Parts;
 UPROPERTY() TObjectPtr<ACameraActor> SceneCamera;
 TWeakObjectPtr<ACharacter> Hero;
 bool bRevealed = false;
 bool bMaskOff = false;
 bool bInputLocked = false;
 float SceneTime = 0.f;
 float RemaskTime = -1.f;
 float Life = 0.f;
 float Yaw = 0.f;
 FVector CameraStart;
 FRotator RotationStart;
 bool IsScene() const;
 void SetInputLocked(bool bLock);
 void ShowDialogue();
 void EndInteraction();
 void Save() const;
 void Cue(float StartHz, float EndHz, float Seconds, float Level) const;
};

