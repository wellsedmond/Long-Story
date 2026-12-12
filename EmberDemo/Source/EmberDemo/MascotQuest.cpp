#include "MascotQuest.h"

#include "Camera/CameraActor.h"
#include "Camera/PlayerCameraManager.h"
#include "Components/AudioComponent.h"
#include "Components/BoxComponent.h"
#include "Engine/World.h"
#include "Engine/GameInstance.h"
#include "GameFramework/Character.h"
#include "GameFramework/CharacterMovementComponent.h"
#include "GameFramework/PlayerController.h"
#include "Kismet/GameplayStatics.h"
#include "Math/RotationMatrix.h"
#include "ProceduralMeshComponent.h"
#include "Sound/SoundWaveProcedural.h"
#include "TimerManager.h"

namespace
{
 const FString GMascot207SaveSlot = TEXT("Upyr.Mascot207.v1");
 struct FMascotVisitState
 {
  bool bRevealed = false, bAccepted = false, bCompleted = false;
 };
 TMap<TWeakObjectPtr<UGameInstance>, FMascotVisitState> MascotVisits;
 constexpr float MaskTuckedAt = 5.34f;
 constexpr float GripStart = .74f;
 constexpr float RemaskDuration = 2.2f;
 float Ease(float Value)
 {
  Value = FMath::Clamp(Value, 0.f, 1.f);
  return Value * Value * (3.f - 2.f * Value);
 }
}

AMascotQuest::AMascotQuest()
{
 PrimaryActorTick.bCanEverTick = true;
 SetRootComponent(CreateDefaultSubobject<USceneComponent>(TEXT("MascotOrigin")));
 Barrier = CreateDefaultSubobject<UBoxComponent>(TEXT("MascotCollision"));
 Barrier->SetupAttachment(GetRootComponent());
 Barrier->SetRelativeLocation(FVector(0, 0, 81));
 Barrier->InitBoxExtent(FVector(32, 45, 80));
 Barrier->SetCollisionProfileName(TEXT("BlockAll"));
 Parts.SetNum(10);

 QuestTitle = NSLOCTEXT("Mascot207","Title","Разоблачение маскота");
 Objective = NSLOCTEXT("Mascot207","Objective","Узнай, зачем он здесь, и выполни его поручение.");
 Opening = NSLOCTEXT("Mascot207","Greeting","Ну всё… раскрыл. Ладно, ты прошёл первую проверку. Держи задание.");
 Answers = {
  NSLOCTEXT("Mascot207","AnswerTask","Что за задание?"),
  NSLOCTEXT("Mascot207","AnswerMask","Так вот кто скрывался под маской!"),
  NSLOCTEXT("Mascot207","AnswerLater","Поговорим позже.")
 };
}

void AMascotQuest::BeginPlay()
{
 Super::BeginPlay();
 Yaw = GetActorRotation().Yaw;
 if(const UMascotSave* Data = Cast<UMascotSave>(UGameplayStatics::LoadGameFromSlot(GMascot207SaveSlot, 0)))
 {
  bRevealed = Data->bRevealed;
  bAccepted = bRevealed && Data->bAccepted;
  bCompleted = bAccepted && Data->bCompleted;
 }
 if(UGameInstance* Instance = GetGameInstance())
 {
  if(const FMascotVisitState* Visit = MascotVisits.Find(TWeakObjectPtr<UGameInstance>(Instance)))
  {
   bRevealed |= Visit->bRevealed;
   bAccepted |= Visit->bAccepted;
   bCompleted |= Visit->bCompleted;
  }
 }
 State = bCompleted ? EMascotQuestState::QuestCompleted : bAccepted ? EMascotQuestState::QuestAccepted :
          bRevealed ? EMascotQuestState::QuestAvailable : EMascotQuestState::Idle;

}

void AMascotQuest::InstallPart(int32 Index, UProceduralMeshComponent* Part)
{
 if(!Part || !Parts.IsValidIndex(Index)) return;
 Part->AttachToComponent(GetRootComponent(), FAttachmentTransformRules::SnapToTargetNotIncludingScale);
 Part->SetRelativeTransform(FTransform::Identity);
 Parts[Index] = Part;
 if(Index == 4 || Index == 5) Part->SetVisibility(bMaskOff);
}

bool AMascotQuest::IsInRange(ACharacter* Player, double Range) const
{
 if(!IsValid(Player)) return false;
 const FVector Delta = Player->GetActorLocation() - GetActorLocation();
 return FMath::Abs(Delta.Z - 83) < 84 && Delta.Size2D() < Range;
}

bool AMascotQuest::TryKick(ACharacter* Player)
{
 if(bMaskOff || LocksInput() || !IsInRange(Player, 145)) return false;
 FVector Direction = GetActorLocation() - Player->GetActorLocation();
 Direction.Z = 0;
 Direction.Normalize();
 if(FVector::DotProduct(Direction, Player->GetActorForwardVector()) < .70) return false;
 Hero = Player;
 SceneTime = 0;
 State = EMascotQuestState::HitReaction;
 SetInputLocked(true);
 Cue(105.f, 48.f, .14f, .18f);
 auto* PC = Cast<APlayerController>(Player->GetController());
 if(!bRevealed && PC)
 {
  FActorSpawnParameters Params;
  Params.SpawnCollisionHandlingOverride = ESpawnActorCollisionHandlingMethod::AlwaysSpawn;
  SceneCamera = GetWorld()->SpawnActor<ACameraActor>(Params);
  if(SceneCamera && PC->PlayerCameraManager)
  {
   CameraStart = PC->PlayerCameraManager->GetCameraLocation();
   RotationStart = PC->PlayerCameraManager->GetCameraRotation();
   SceneCamera->SetActorLocationAndRotation(CameraStart, RotationStart);
   PC->SetViewTarget(SceneCamera);
  }
 }
 return true;
}

bool AMascotQuest::TryTalk(ACharacter* Player)
{
 if(!bMaskOff || RemaskTime >= 0.f || LocksInput() || !IsInRange(Player, 200)) return false;
 Hero = Player;
 ShowDialogue();
 return true;
}

void AMascotQuest::ShowDialogue()
{
 State = EMascotQuestState::Dialogue;
 SetInputLocked(true);
 Cue(480.f, 650.f, .16f, .07f);
}

void AMascotQuest::SetInputLocked(bool bLock)
{
 if(bInputLocked == bLock) return;
 if(auto* PC = Hero.IsValid() ? Cast<APlayerController>(Hero->GetController()) : nullptr)
 {
  PC->SetIgnoreMoveInput(bLock);
  PC->SetIgnoreLookInput(bLock);
  if(bLock) Hero->GetCharacterMovement()->StopMovementImmediately();
 }
 bInputLocked = bLock;
}

bool AMascotQuest::IsScene() const
{
 return State == EMascotQuestState::HitReaction || State == EMascotQuestState::Unmasking;
}

bool AMascotQuest::LocksInput() const
{
 return IsScene() || IsDialogue();
}

void AMascotQuest::EndInteraction()
{
 State = bCompleted ? EMascotQuestState::QuestCompleted : bAccepted ? EMascotQuestState::QuestAccepted : EMascotQuestState::QuestAvailable;
 SetInputLocked(false);
 if(SceneCamera)
 {
  if(auto* PC = Hero.IsValid() ? Cast<APlayerController>(Hero->GetController()) : nullptr)
   PC->SetViewTargetWithBlend(Hero.Get(), .35f);
  SceneCamera->SetLifeSpan(.42f);
  SceneCamera = nullptr;
 }
}

void AMascotQuest::Answer(int32 Choice)
{
 if(!IsDialogue() || Choice < 0 || Choice > 2) return;
 if(Choice < 2 && !bAccepted)
 {
  bAccepted = true;
  Save();
  Cue(510.f, 1000.f, .40f, .10f);
 }
 EndInteraction();
}

void AMascotQuest::CompleteQuest()
{
 if(!bAccepted || bCompleted || LocksInput()) return;
 bCompleted = true;
 State = EMascotQuestState::QuestCompleted;
 Save();
}

void AMascotQuest::Save() const
{
 UMascotSave* Data = NewObject<UMascotSave>();
 Data->bRevealed = bRevealed;
 Data->bAccepted = bAccepted;
 Data->bCompleted = bCompleted;
 for(auto It=MascotVisits.CreateIterator();It;++It)if(!It.Key().IsValid())It.RemoveCurrent();
 if(UGameInstance* Instance = GetGameInstance())
  MascotVisits.Add(TWeakObjectPtr<UGameInstance>(Instance), FMascotVisitState{bRevealed,bAccepted,bCompleted});
 if(!UGameplayStatics::SaveGameToSlot(Data, GMascot207SaveSlot, 0))
  UE_LOG(LogTemp, Warning, TEXT("Mascot 207: could not write SaveGame slot."));

}

void AMascotQuest::Cue(float StartHz, float EndHz, float Seconds, float Level) const
{
 constexpr int32 Rate = 22050;
 const int32 Count = FMath::RoundToInt(Seconds * Rate);
 TArray<int16> Samples;
 Samples.SetNumUninitialized(Count);
 float WavePhase = 0.f;
 for(int32 I = 0; I < Count; ++I)
 {
  const float T = static_cast<float>(I) / Count;
  WavePhase += 2.f * PI * FMath::Lerp(StartHz, EndHz, T) / Rate;
  const float Envelope = FMath::Min(1.f, T * 40.f) * FMath::Square(1.f - T);
  Samples[I] = static_cast<int16>(32767.f * Level * Envelope * (FMath::Sin(WavePhase) + .17f * FMath::Sin(2.f * WavePhase)));
 }
 auto* Sound = NewObject<USoundWaveProcedural>();
 Sound->NumChannels = 1;
 Sound->SetSampleRate(Rate);
 Sound->Duration = Seconds;
 Sound->QueueAudio(reinterpret_cast<const uint8*>(Samples.GetData()), Samples.Num() * sizeof(int16));
 if(auto* Audio = UGameplayStatics::SpawnSoundAtLocation(this, Sound, GetActorLocation()))
 {
  FTimerHandle StopTimer;
  GetWorld()->GetTimerManager().SetTimer(StopTimer, FTimerDelegate::CreateWeakLambda(Audio, [Audio](){Audio->Stop();}), Seconds + .07f, false);
 }
}

void AMascotQuest::Tick(float DeltaSeconds)
{
 Super::Tick(DeltaSeconds);
 Life += DeltaSeconds;
 if(!Hero.IsValid()) Hero = Cast<ACharacter>(UGameplayStatics::GetPlayerPawn(this, 0));
 const bool bScene = IsScene();
 if(IsInRange(Hero.Get(), 430))
 {
  const float Target = (Hero->GetActorLocation() - GetActorLocation()).Rotation().Yaw;
  Yaw = FMath::FixedTurn(Yaw, Target, DeltaSeconds * 195.f);
 }
 if(bScene)
 {
  const float Before = SceneTime;
  SceneTime += DeltaSeconds;
  if(Before < .24f && SceneTime >= .24f) Cue(135.f, 66.f, .29f, .11f);
  if(Before < 1.4f && SceneTime >= 1.4f) Cue(342.f, 115.f, .36f, .05f);
  if(SceneTime >= 1.2f) State = EMascotQuestState::Unmasking;
 }
 if(RemaskTime >= 0.f)
 {
  RemaskTime += DeltaSeconds;
  if(RemaskTime >= RemaskDuration)
  {
   RemaskTime = -1.f;
   bMaskOff = false;
  }
 }
 else if(bMaskOff && !LocksInput() && Hero.IsValid())
 {
  const FVector Away = Hero->GetActorLocation() - GetActorLocation();
  if(Away.SizeSquared2D() >= FMath::Square(300.) &&
     FVector::DotProduct(Away.GetSafeNormal2D(), Hero->GetActorForwardVector()) > 0.)
  {
   RemaskTime = 0.f;
   Cue(342.f, 115.f, .36f, .05f);
  }
 }

 const bool bPosingMask = bScene || RemaskTime >= 0.f;
 // Reverse the grip and lift sequence while keeping the shoulders anchored.
 const float PoseTime = RemaskTime >= 0.f ? FMath::Lerp(MaskTuckedAt, GripStart, RemaskTime / RemaskDuration) : SceneTime;
 const float Lift = bPosingMask ? Ease((PoseTime - 1.42f) / 2.f) : bMaskOff ? 1.f : 0.f;
 const float Tuck = bPosingMask ? Ease((PoseTime - 3.52f) / 1.82f) : bMaskOff ? 1.f : 0.f;
 const float Recoil = bScene ? 23.f * FMath::Sin(PI * FMath::Clamp(SceneTime / .83f, 0.f, 1.f)) : 0.f;

 const float Breathe = 1.2f * FMath::Sin(Life * 2.35f);
 const FRotator Spin(0, Yaw, 0);
 const FVector HeadOffset(38.f * Tuck - Recoil, 48.f * Tuck, 60.f * Lift * (1.f - Tuck) - 79.f * Tuck);
 for(int32 Index : {0, 1, 4, 5})
 {
  if(!Parts[Index]) continue;
  const FVector Local = Index == 0 ? FVector(-Recoil, 0, Breathe) :
                         Index == 1 ? HeadOffset : FVector(-Recoil, 0, 0);
  const float Turn = Index == 1 ? -FMath::RadiansToDegrees(.53f) * Tuck +
   (!bPosingMask && !bMaskOff ? 7.f * FMath::Sin(Life * 1.4f) : 0.f) : 0.f;
  Parts[Index]->SetWorldLocationAndRotation(GetActorLocation() + Spin.RotateVector(Local), FRotator(0, Yaw + Turn, 0));
 }
 if(Parts[4]) Parts[4]->SetVisibility(Lift > .17f);
 if(Parts[5]) Parts[5]->SetVisibility(Lift > .17f);

 // Rigid upper arm, sleeve and paw meshes share fixed joint positions.
 // A two-link solve keeps each elbow on the outside as its wrist follows the mask.
 const auto PlaceLimb = [&](int32 Index, const FVector& Origin, const FVector& Direction)
 {
  if(!Parts[Index]) return;
  const FVector Axis = Direction.GetSafeNormal();
  const FVector SideAxis = FVector::CrossProduct(Axis, FVector::ForwardVector).GetSafeNormal();
  const FQuat LocalRotation = FRotationMatrix::MakeFromZY(Axis, SideAxis).ToQuat();
  Parts[Index]->SetWorldLocationAndRotation(GetActorLocation() + Spin.RotateVector(Origin), Spin.Quaternion() * LocalRotation);
 };
 const float Raise = bPosingMask ? Ease((PoseTime - GripStart) / .68f) : 1.f;
 const float Reaction = bScene ? 12.f * FMath::Sin(PI * FMath::Clamp((SceneTime - .10f) / .60f, 0.f, 1.f)) : 0.f;
 const FRotator MaskTurn(0, -FMath::RadiansToDegrees(.53f) * Tuck, 0);
 for(int32 Index=0; Index<2; ++Index)
 {
  const double Side = Index==0 ? -1. : 1.;
  const FVector Shoulder(-1.7 - Recoil, Side * 35.5, 147.5 + Breathe);
  const FVector Idle(29. - Recoil, Side * (42. + Reaction + .9 * FMath::Sin(Life*2.7 + Index)),
    103.5 + Breathe + Reaction*.5 + 1.2*FMath::Cos(Life*2. + Index));
  const double GripOffset = Index==0 ? -38.3 : 37. - 61.*Tuck;
  const FVector Grip = HeadOffset + MaskTurn.RotateVector(FVector(22., GripOffset, 167.7));
  const float Hold = Index==0 ? Raise * (1.f-Ease((PoseTime-3.85f)/1.07f)) : Raise;
  const float Amount = bPosingMask ? Hold : bMaskOff && Index==1 ? 1.f : 0.f;
  const FVector Target = FMath::Lerp(Idle, Grip, Amount);
  const FVector Offset = Target - Shoulder;
  const FVector Axis = Offset.GetSafeNormal();
  constexpr double Upper = 43.5, Forearm = 41.2;
  const double Distance = FMath::Clamp(Offset.Size(), 7.5, Upper+Forearm-.8);
  const double Along = (Distance*Distance+Upper*Upper-Forearm*Forearm)/(2.*Distance);
  const FVector Pole(.39,Side,0);
  const FVector Bend = (Pole-Axis*FVector::DotProduct(Pole,Axis)).GetSafeNormal();
  const FVector Elbow = Shoulder + Axis*Along + Bend * FMath::Sqrt(FMath::Max(0., Upper*Upper-Along*Along));
  const FVector Wrist = Shoulder + Axis*Distance;
  const FVector Fingers = FMath::Lerp((Wrist-Elbow).GetSafeNormal(), FVector(-.2, Index==0 ? 1. : Tuck-.84, .46).GetSafeNormal(), Amount);
  PlaceLimb(2+Index, Shoulder, Elbow-Shoulder);
  PlaceLimb(6+Index, Elbow, Wrist-Elbow);
  PlaceLimb(8+Index, Wrist, Fingers);
 }
 if(bScene && SceneCamera)
 {
  const float F = Ease(SceneTime / 4.7f);
  const FRotator Angle(0, Yaw + 21.f - 13.f * F, 0);
  const FVector End = GetActorLocation() + Angle.Vector() * (240.f - 87.f * F) + FVector(0, 0, 179.f + 18.f * (1.f - F));
  const FVector Focus = GetActorLocation() + FVector(0, 0, 137.f + 36.f * F + 28.f * Lift * (1.f - Tuck));
  const float Blend = Ease(SceneTime / .8f);
  SceneCamera->SetActorLocationAndRotation(FMath::Lerp(CameraStart, End, Blend), FMath::Lerp(RotationStart, (Focus - End).Rotation(), Blend));
 }
 if(bScene && SceneTime >= (bRevealed ? MaskTuckedAt : 7.f))
 {
  bMaskOff = true;
  if(bRevealed)
  {
   EndInteraction();
  }
  else
  {
   bRevealed = true;
   Save();
   ShowDialogue();
  }
 }
}

void AMascotQuest::EndPlay(const EEndPlayReason::Type Reason)
{
 SetInputLocked(false);
 if(SceneCamera) SceneCamera->Destroy();
 Super::EndPlay(Reason);
}

