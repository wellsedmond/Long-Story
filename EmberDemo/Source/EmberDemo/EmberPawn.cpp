#include "EmberPawn.h"
#include "MascotQuest.h"
#include "TicketTerminal.h"
#include "MerchKiosk.h"
#include "Components/WidgetInteractionComponent.h"
#include "Components/WidgetComponent.h"
#include "Kismet/GameplayStatics.h"
#include "Camera/CameraTypes.h"
#include "EngineUtils.h"
#include "ProceduralMeshComponent.h"
#include "Components/SkyAtmosphereComponent.h"
#include "Components/BoxComponent.h"
#include "GameFramework/Controller.h"
#include "Camera/CameraComponent.h"
#include "GameFramework/SpringArmComponent.h"
#include "GameFramework/CharacterMovementComponent.h"
#include "Components/CapsuleComponent.h"
#include "Components/InputComponent.h"
#include "Components/StaticMeshComponent.h"
#include "Engine/StaticMesh.h"
#include "Engine/World.h"
#include "Engine/Canvas.h"
#include "GameFramework/PlayerController.h"
#include "Engine/StaticMeshActor.h"
#include "Engine/DirectionalLight.h"
#include "Engine/SkyLight.h"
#include "GameFramework/PlayerStart.h"
#include "Materials/MaterialInterface.h"
#include "Misc/FileHelper.h"
#include "Misc/Paths.h"
#include "Serialization/MemoryReader.h"
#include "Modules/ModuleManager.h"
#if WITH_EDITOR
#include "ImageUtils.h"
#include "Engine/Texture2D.h"
#include "Materials/MaterialExpressionTextureSample.h"
#include "Materials/Material.h"
#include "Materials/MaterialExpressionVertexColor.h"
#endif
IMPLEMENT_PRIMARY_GAME_MODULE(FDefaultGameModuleImpl, EmberDemo, "EmberDemo");

AEmberMode::AEmberMode(){ DefaultPawnClass=AEmberPawn::StaticClass(); HUDClass=AEmberHUD::StaticClass(); }
void AEmberMode::InitGame(const FString& Map,const FString& Options,FString& Error)
{
 Super::InitGame(Map,Options,Error);
 UWorld* W=GetWorld();
 FActorSpawnParameters S;
 S.SpawnCollisionHandlingOverride=ESpawnActorCollisionHandlingMethod::AlwaysSpawn;
 W->SpawnActor<APlayerStart>(FVector(-2200,0,90),FRotator::ZeroRotator,S);
 W->SpawnActor<ADirectionalLight>(FVector(0,0,700),FRotator(-43,64,0),S);
 W->SpawnActor<ASkyAtmosphere>(FVector::ZeroVector,FRotator::ZeroRotator,S);
 W->SpawnActor<ASkyLight>(FVector(0,0,800),FRotator::ZeroRotator,S);
}
AEmberPawn::AEmberPawn()
{
 PrimaryActorTick.bCanEverTick=true;
 GetCapsuleComponent()->InitCapsuleSize(37,83);
 bUseControllerRotationYaw=false;
 auto* Move=GetCharacterMovement();
 Move->bOrientRotationToMovement=true;
 Move->RotationRate=FRotator(0,580,0);
 Move->JumpZVelocity=462;
 Move->AirControl=.4f;
 Move->MaxWalkSpeed=428.8f;
 Move->BrakingDecelerationWalking=1700;
 Body=CreateDefaultSubobject<UProceduralMeshComponent>(TEXT("EmberBody"));
 Body->SetupAttachment(GetRootComponent());
 Body->SetRelativeLocation(FVector(0,0,-83));
 Body->SetCollisionEnabled(ECollisionEnabled::NoCollision);
 Touch=CreateDefaultSubobject<UWidgetInteractionComponent>(TEXT("TerminalPointer"));
 Touch->SetupAttachment(GetRootComponent());
 Touch->InteractionSource=EWidgetInteractionSource::Mouse;
 Touch->InteractionDistance=400;
 Touch->bEnableHitTesting=false;
 auto* Arm=CreateDefaultSubobject<USpringArmComponent>(TEXT("Boom"));
 Arm->SetupAttachment(GetRootComponent());
 Arm->TargetArmLength=335;
 Arm->bEnableCameraLag=true;
 Arm->CameraLagSpeed=14.f;
 Arm->CameraLagMaxDistance=32.f;
 Arm->TargetOffset=FVector(0,0,65);
 Arm->bUsePawnControlRotation=true;
 auto* Cam=CreateDefaultSubobject<UCameraComponent>(TEXT("Camera"));
 Cam->SetupAttachment(Arm,USpringArmComponent::SocketName);
 Cam->bUsePawnControlRotation=false;Cam->FieldOfView=84;
}
void AEmberPawn::SetupPlayerInputComponent(UInputComponent* Input)
{
 Super::SetupPlayerInputComponent(Input);
 Input->BindKey(EKeys::Escape,IE_Pressed,this,&AEmberPawn::ExitTerminal);
 Input->BindKey(EKeys::LeftMouseButton,IE_Pressed,this,&AEmberPawn::PressDisplay).bConsumeInput=false;
 Input->BindKey(EKeys::LeftMouseButton,IE_Released,this,&AEmberPawn::ReleaseDisplay).bConsumeInput=false;
 Input->BindAxis("Forward",this,&AEmberPawn::Forward);
 Input->BindAxis("Right",this,&AEmberPawn::Right);
 Input->BindAxis("Turn",this,&APawn::AddControllerYawInput);
 Input->BindAxis("Look",this,&APawn::AddControllerPitchInput);
 Input->BindAction("Jump",IE_Pressed,this,&AEmberPawn::Grab);
 Input->BindAction("Jump",IE_Released,this,&AEmberPawn::ReleaseGrip);
 Input->BindAction("Interact",IE_Pressed,this,&AEmberPawn::Interact);
 Input->BindAction("Kick",IE_Pressed,this,&AEmberPawn::Kick);
 Input->BindAction("QuestJournal",IE_Pressed,this,&AEmberPawn::QuestJournal);
 Input->BindAction("QuestChoice0",IE_Pressed,this,&AEmberPawn::QuestChoice0);
 Input->BindAction("QuestChoice1",IE_Pressed,this,&AEmberPawn::QuestChoice1);
 Input->BindAction("QuestChoice2",IE_Pressed,this,&AEmberPawn::QuestChoice2);
 Input->BindAction("Run",IE_Pressed,this,&AEmberPawn::Run);
 Input->BindAction("Run",IE_Released,this,&AEmberPawn::Walk);
}
void AEmberPawn::Forward(float V){UpInput=V;if(MaskedInput()||KickTime>0||OnWall||Vaulting||RollTime>0)return;AddMovementInput(FRotator(0,GetControlRotation().Yaw,0).Vector(),V);}
void AEmberPawn::Right(float V){AcrossInput=V;if(MaskedInput()||KickTime>0||OnWall||Vaulting||RollTime>0)return;AddMovementInput(FRotator(0,GetControlRotation().Yaw+90,0).Vector(),V);}
void AEmberPawn::Run(){Fast=true;}
void AEmberPawn::Walk(){Fast=false;}
void AEmberPawn::BeginPlay()
{
 Super::BeginPlay();
 TArray<uint8> Bytes;
 if(!FFileHelper::LoadFileToArray(Bytes,*(FPaths::ProjectContentDir()/TEXT("EmberData/body.bin")))){
  UE_LOG(LogTemp,Error,TEXT("Missing EmberData/body.bin"));return;
 }
 FMemoryReader R(Bytes);
 int32 Count,IndexCount;
 R<<Count<<IndexCount;
 if(Count!=57795 || IndexCount!=269640 || Bytes.Num()!=8+Count*48+IndexCount*4+284*52*48)return;
 Base.SetNum(Count);Normal.SetNum(Count);Points.SetNum(Count);Normals.SetNum(Count);Colors.SetNum(Count);Weights.SetNum(Count);Indices.SetNum(IndexCount);
 for(int32 i=0;i<Count;i++){
  float X,Y,Z,A,B,C;
  R<<X<<Y<<Z<<A<<B<<C;
  Base[i]=FVector(X,Y,Z);Normal[i]=FVector(A,B,C);
  uint8 Red,Green,Blue,Alpha;
  R<<Red<<Green<<Blue<<Alpha;
  Colors[i]=FLinearColor::FromSRGBColor(FColor(Red,Green,Blue,Alpha)).ToFColor(false);
  auto& Skin=Weights[i];for(uint8& Joint:Skin.Joint){R<<Joint;if(Joint>=52)return;}
  for(float& Weight:Skin.Weight)R<<Weight;
 }
 R.Serialize(Indices.GetData(),IndexCount*4);
 for(int32 Id:Indices)if(Id<0||Id>=Count)return;
 Frames.SetNum(284*52*12);
 R.Serialize(Frames.GetData(),Frames.Num()*4);
 if(R.IsError()){Frames.Empty();return;}
 TArray<FVector2D> BodyUV;
#if WITH_EDITOR
 TArray<uint8> UVBytes;
 if(FFileHelper::LoadFileToArray(UVBytes,*(FPaths::ProjectContentDir()/TEXT("EmberData/Long.uv"))) && UVBytes.Num()==Count*8)
 {
  FMemoryReader UVReader(UVBytes);
  BodyUV.Reserve(Count);
  for(int32 i=0;i<Count;i++){
   float U,V;
   UVReader<<U<<V;
   BodyUV.Emplace(U,V);
  }
 }
#endif
 Body->CreateMeshSection(0,Base,Indices,Normal,BodyUV,Colors,TArray<FProcMeshTangent>(),false);
#if WITH_EDITOR
 UMaterial* Mat=NewObject<UMaterial>(GetTransientPackage(),NAME_None,RF_Transient);
 Mat->TwoSided=true;
 auto* Color=NewObject<UMaterialExpressionVertexColor>(Mat);
 Mat->GetExpressionCollection().AddExpression(Color);
 Mat->GetEditorOnlyData()->BaseColor.Connect(0,Color);
 Mat->PreEditChange(nullptr);
 Mat->PostEditChange();
 Body->SetMaterial(0,Mat);
#else
 Body->SetMaterial(0,LoadObject<UMaterialInterface>(nullptr,TEXT("/Engine/EngineDebugMaterials/VertexColor.VertexColor")));
#endif
 MakePark();
 InstallTerminals();
#if WITH_EDITOR
 // Park pieces share the vertex-color material. Override only the player.
 if(BodyUV.Num()==Count)
 {
  if(auto* Atlas=FImageUtils::ImportFileAsTexture2D(FPaths::ProjectContentDir()/TEXT("EmberData/Long.png")))
  {
   UMaterial* Jersey=NewObject<UMaterial>(GetTransientPackage(),NAME_None,RF_Transient);
   Jersey->TwoSided=true;
   auto* Sample=NewObject<UMaterialExpressionTextureSample>(Jersey);
   Sample->Texture=Atlas;
   Jersey->GetExpressionCollection().AddExpression(Sample);
   Jersey->GetEditorOnlyData()->BaseColor.Connect(0,Sample);
   Jersey->PreEditChange(nullptr);
   Jersey->PostEditChange();
   Body->SetMaterial(0,Jersey);
  }
 }
#endif
 if(GetController())GetController()->SetControlRotation(FRotator(-2.6,0,0));
}
void AEmberPawn::Tick(float Dt)
{
 Super::Tick(Dt);
 UpdatePark(Dt);
 UpdateTerminal(Dt);
 if(KickTime>0)
 {
  KickTime=FMath::Max(0.f,KickTime-Dt);
  if(!bKickContact&&KickTime<=.38f)
  {
   bKickContact=true;
   if(Mascot)Mascot->TryKick(this);
  }
 }
 if(Frames.IsEmpty())return;
 if(GetActorLocation().Z<-500){SetActorLocation(FVector(0,0,100));GetCharacterMovement()->StopMovementImmediately();}
 const float Speed=GetVelocity().Size2D();
 const FVector At=GetActorLocation();
 const FVector2D Out(At.X-14400.-FMath::Clamp(At.X-14400.,-600.,600.),At.Y-FMath::Clamp(double(At.Y),-2200.,2200.));
 const double D=Out.Size()-800.;
 const double Radial=FVector2D::DotProduct(Out.GetSafeNormal(),FVector2D(GetVelocity().X,GetVelocity().Y));
 const bool Tier=FMath::Abs(Radial)>30&&((D>240&&D<1160)||(D>1600&&D<2720))&&FMath::Abs(At.Z-90.-(D<1400?5.+(D-240)*.386:360.+(D-1600)*.492))<85;
 const bool Steps=Tier||FMath::Abs(GetVelocity().X)>30&&
 ((At.X>6950&&At.X<7980&&FMath::Abs(At.Y)<1750)||
 (At.X>11840&&At.X<12760&&FMath::Abs(At.Y)<200)||
 (At.X>10280&&At.X<11400&&FMath::Abs(FMath::Abs(At.Y)-650)<180));
 const bool GoingUp=Tier?Radial>0:(At.X<8200)==(GetVelocity().X>0);
 const int State=ActiveTerminal&&!LeavingTerminal&&TerminalBlend<.62f?1:RollTime>0?6:Vaulting?5:OnWall?4:GetCharacterMovement()->IsFalling()?3:(Speed<5?0:(Steps?(GoingUp?7:8):(Speed<490?1:2)));
 if(State!=Prev){if(State==3 || Prev==3 || State==0)Phase=0;Prev=State;}
 const int Start[]={0,73,104,125,150,183,206,234,259};
 const int Length[]={72,30,20,24,32,22,27,24,24};
 float Rate=ActiveTerminal?1.5f:OnWall?((FMath::Abs(UpInput)+FMath::Abs(AcrossInput)>0)?1.5f:0.f):State==1?Speed/210.f:(State==2?Speed/445.f:1.f);
 if(State>=7)Rate=Speed>490?2.52f:1.81f;
 Phase+=Dt*30*Rate/Length[State];
 Phase=RollTime>0?FMath::Min(.9999f,1.f-RollTime/.9f):Vaulting?FMath::Min(.9999f,VaultT):State==3?FMath::Min(Phase,0.9999f):FMath::Frac(Phase);
 const float Pos=Start[State]+Length[State]*Phase;
 int K=FMath::FloorToInt(Pos);
 for(int j=0;j<624;j++){
  float Target=FMath::Lerp(Frames[K*624+j],Frames[(K+1)*624+j],Pos-K);
  Palette[j]=Ready&&!Vaulting&&RollTime<=0?FMath::Lerp(Palette[j],Target,FMath::Min(1.f,Dt*25)):Target;
 }
 Ready=true;
 float KickPalette[624];
 const float* SkinPalette=Palette;
 if(KickTime>0)
 {
  FMemory::Memcpy(KickPalette,Palette,sizeof(Palette));
  const float Angle=1.6f*FMath::Sin(PI*(1.f-KickTime/.66f));
  const FVector Pivot(0,8.332,72.716);
  const float* Hip=Palette+48*12;
  const FVector Center(
   Hip[0]*Pivot.X+Hip[1]*Pivot.Y+Hip[2]*Pivot.Z+Hip[3],
   Hip[4]*Pivot.X+Hip[5]*Pivot.Y+Hip[6]*Pivot.Z+Hip[7],
   Hip[8]*Pivot.X+Hip[9]*Pivot.Y+Hip[10]*Pivot.Z+Hip[11]);
  const float C=FMath::Cos(Angle),S=FMath::Sin(Angle);
  for(int32 Bone=48;Bone<=51;Bone++)
  {
   const int32 O=Bone*12;
   for(int32 J=0;J<4;J++)
   {
    const double CX=J==3?Center.X:0.,CZ=J==3?Center.Z:0.;
    const double X=Palette[O+J]-CX,Z=Palette[O+8+J]-CZ;
    KickPalette[O+J]=C*X-S*Z+CX;
    KickPalette[O+8+J]=S*X+C*Z+CZ;
   }
  }
  SkinPalette=KickPalette;
 }
 for(int i=0;i<Base.Num();i++){
  const auto& Skin=Weights[i];
  const FVector& P=Base[i];const FVector& N=Normal[i];
  float M[12]={};
  for(int k=0;k<4;k++){
   if(Skin.Weight[k]==0.f)continue;
   const float* Bone=SkinPalette+Skin.Joint[k]*12;
   for(int j=0;j<12;j++)M[j]+=Bone[j]*Skin.Weight[k];
  }
  for(int j=0;j<3;j++){
   const float* Row=M+j*4;
   Points[i][j]=Row[0]*P.X+Row[1]*P.Y+Row[2]*P.Z+Row[3];
   Normals[i][j]=Row[0]*N.X+Row[1]*N.Y+Row[2]*N.Z;
  }
  Normals[i].Normalize();
 }
 Body->UpdateMeshSection(0,Points,Normals,TArray<FVector2D>(),Colors,TArray<FProcMeshTangent>());
}

void AEmberPawn::MakePark()
{
 TArray<uint8> Data;
 if(!FFileHelper::LoadFileToArray(Data,*(FPaths::ProjectContentDir()/TEXT("EmberData/park.bin"))))return;
 FMemoryReader R(Data);
 int32 Num,NumIndices,GateStart,Count;
 R<<Num<<NumIndices<<GateStart<<Count;
 if(Num<1||Num>2200000||NumIndices<1||NumIndices>3500000||GateStart<=0||GateStart>=NumIndices||Count<0||Count>3600||Data.Num()!=16+40*Num+4*NumIndices+28*Count)return;
 TArray<FVector> P,N;
 TArray<FVector2D> KitUV;
 TArray<FColor> C;
 TArray<int32> I;
 TArray<float> K;
 for(int32 j=0;j<Num;j++){
  float x,y,z,nx,ny,nz,r,g,b,k;
  R<<x<<y<<z<<nx<<ny<<nz<<r<<g<<b<<k;
  P.Add(FVector(z,x,y)*100);
  N.Add(FVector(nz,nx,ny).GetSafeNormal());
  C.Add(FLinearColor::FromSRGBColor(FColor(uint8(r*255+.5),uint8(g*255+.5),uint8(b*255+.5))).ToFColor(false));
  K.Add(k);KitUV.Add(FVector2D(r,g));
 }
 I.SetNum(NumIndices);R.Serialize(I.GetData(),NumIndices*4);
 for(int32 j:I)if(j<0||j>=Num)return;
 for(int32 j=0;j<NumIndices;j+=3)Swap(I[j],I[j+2]);
 auto* Site=GetWorld()->SpawnActor<AActor>();
 if(!Site)return;
 auto* Park=NewObject<UProceduralMeshComponent>(Site);
 Site->SetRootComponent(Park);Park->SetCollisionEnabled(ECollisionEnabled::NoCollision);Park->RegisterComponent();
 LongMerch::Install(Park,Body->GetMaterial(0),Terminals);
 auto MakeBox=[Site](FVector Pos,FVector Half){
  auto* B=NewObject<UBoxComponent>(Site);
  B->SetupAttachment(Site->GetRootComponent());B->SetRelativeLocation(Pos);
  B->InitBoxExtent(Half);B->SetCollisionProfileName(TEXT("BlockAll"));B->RegisterComponent();return B;
 };
 for(int32 j=0;j<Count;j++){
  float x,y,z,w,h,d,k;R<<x<<y<<z<<w<<h<<d<<k;
  auto* B=MakeBox(FVector(z,x,y+h*.5)*100,FVector(d,w,h)*50);
  if(k>=20&&k<24){ServiceBlocks.Add(B);ServiceIds.Add(int32(k)-20);}
  if(k>900.f)B->SetRelativeRotation(FRotator(0,FMath::RadiansToDegrees(k-1000.f),0));
  if(k==2)B->ComponentTags.Add(TEXT("Parkour"));
 }
 GateBlock=MakeBox(FVector(8400,0,515),FVector(15,200,155));
 auto BuildPiece=[&](int32 Begin,int32 End,int32 Key,FVector Pivot){
  auto* Piece=NewObject<UProceduralMeshComponent>(Site);
  Piece->SetupAttachment(Park);Piece->SetRelativeLocation(Pivot);
  Piece->SetCollisionEnabled(ECollisionEnabled::NoCollision);Piece->RegisterComponent();
  TArray<FVector> DP,DN;TArray<FColor> DC;TArray<int32> DI;TArray<FVector2D> DUV;
  for(int32 j=Begin;j<End;j++){int32 Id=I[j];if(int32(K[Id])!=Key)continue;DI.Add(DP.Num());DP.Add(P[Id]-Pivot);DN.Add(N[Id]);DC.Add(C[Id]);DUV.Add(KitUV[Id]);}
  Piece->CreateMeshSection(0,DP,DI,DN,DUV,DC,TArray<FProcMeshTangent>(),false);
  Piece->SetMaterial(0,Body->GetMaterial(0));return Piece;
 };
 LeftDoor=BuildPiece(GateStart,NumIndices,-5,FVector::ZeroVector);
 RightDoor=BuildPiece(GateStart,NumIndices,5,FVector::ZeroVector);
 IceBlock=MakeBox(FVector(12989,0,150),FVector(7,100,150));
 for(int32 n=0;n<4;++n)ServiceDoors.Add(BuildPiece(GateStart,NumIndices,20+n,FVector::ZeroVector));
 HomePanel=BuildPiece(GateStart,NumIndices,13,FVector::ZeroVector);
 AwayPanel=BuildPiece(GateStart,NumIndices,14,FVector::ZeroVector);
 HomeBlock=MakeBox(FVector(12842,318,100),FVector(6,100,100));
 AwayBlock=MakeBox(FVector(12842,-318,100),FVector(6,100,100));
 IceDoor=BuildPiece(GateStart,NumIndices,11,FVector::ZeroVector);

 int32 FirstNPC=GateStart;
 while(FirstNPC>0&&K[I[FirstNPC-1]]>=100.f)--FirstNPC;
 // The current arena mesh contains the foyer at the same coordinates as the browser.
 // Axis-aligned vestibule collision already covers the front entrance.
 for(int32 Segment=0;Segment<128;Segment++)
 {
  const double A=2.*PI*(Segment-.5)/128., B=2.*PI*(Segment+.5)/128.;
  auto Ring=[&](double Angle,double R,double Height){return FVector(14400.-R*FMath::Cos(Angle),R*1.22*FMath::Sin(Angle),Height);};
  const FVector L=Ring(A,5310,351),H=Ring(B,5310,351);
  const FRotator Rotation(0,(H-L).Rotation().Yaw-90.,0);
  MakeBox((L+H)*.5,FVector(375,FVector::Dist(L,H)*.5+22,12))->SetRelativeRotation(Rotation);
  if(Segment>=4&&Segment<=124)
   MakeBox(Ring((A+B)*.5,5670,562),FVector(11,FVector::Dist(L,H)*.54+8,200))->SetRelativeRotation(Rotation);
  if(Segment%16!=0)
   MakeBox(Ring((A+B)*.5,4950,563),FVector(11,FVector::Dist(L,H)*.49+7,200))->SetRelativeRotation(Rotation);
 }
 for(TActorIterator<AMascotQuest> It(GetWorld());It;++It){Mascot=*It;break;}
 if(!Mascot)Mascot=GetWorld()->SpawnActor<AMascotQuest>(FVector(14850.,-6562.38,363.),FRotator::ZeroRotator);
 if(Mascot)for(int32 Part=0;Part<10;++Part)
 {
  auto* MascotPart=BuildPiece(FirstNPC,GateStart,450+Part,FVector::ZeroVector);
 #if WITH_EDITOR
  if(Part==5)
   if(auto* Photo=FImageUtils::ImportFileAsTexture2D(FPaths::ProjectContentDir()/TEXT("EmberData/mascot-face.jpg")))
   {
    auto* Portrait=NewObject<UMaterial>(GetTransientPackage(),NAME_None,RF_Transient);
    Portrait->TwoSided=true;
    auto* Sample=NewObject<UMaterialExpressionTextureSample>(Portrait);
    Sample->Texture=Photo;
    Portrait->GetExpressionCollection().AddExpression(Sample);
    Portrait->GetEditorOnlyData()->EmissiveColor.Connect(0,Sample);
    Portrait->PreEditChange(nullptr);Portrait->PostEditChange();
    MascotPart->SetMaterial(0,Portrait);
   }
 #endif
  Mascot->InstallPart(Part,MascotPart);
 }
 // These sections are replaced by physical actors, including the gate leaves.
 int32 Write=0;
 for(int32 J=0;J<FirstNPC;J+=3){
  const int32 Kind=int32(K[I[J]]);
  if(Kind>=500||(Kind>=50&&Kind<58))continue;
  for(int32 L=0;L<3;L++)I[Write++]=I[J+L];
 }
 I.SetNum(Write);

 Park->CreateMeshSection(0,P,I,N,TArray<FVector2D>(),C,TArray<FProcMeshTangent>(),false);
 Park->SetMaterial(0,Body->GetMaterial(0));
#if WITH_EDITOR
 UMaterial* Lit=NewObject<UMaterial>(GetTransientPackage(),NAME_None,RF_Transient);
 Lit->TwoSided=true;
 auto* VC=NewObject<UMaterialExpressionVertexColor>(Lit);
 Lit->GetExpressionCollection().AddExpression(VC);
 Lit->GetEditorOnlyData()->EmissiveColor.Connect(0,VC);
 Lit->PreEditChange(nullptr);Lit->PostEditChange();
 TArray<int32> ArenaI,OutdoorI,KitI;
 UTexture2D* Atlas=FImageUtils::ImportFileAsTexture2D(FPaths::ProjectContentDir()/TEXT("EmberData/kit.jpg"));
 for(int32 j=0;j<I.Num();j+=3){
  int32 Id=I[j];bool Inside=K[Id]>=7.f|| (P[Id].X>8400&&P[Id].X<10100&&FMath::Abs(P[Id].Y)<995&&P[Id].Z<860);
  auto& Group=(Atlas&&K[Id]==31.f)?KitI:(Inside?ArenaI:OutdoorI);
  Group.Add(I[j]);Group.Add(I[j+1]);Group.Add(I[j+2]);
 }
 Park->CreateMeshSection(0,P,OutdoorI,N,TArray<FVector2D>(),C,TArray<FProcMeshTangent>(),false);
 Park->CreateMeshSection(1,P,ArenaI,N,TArray<FVector2D>(),C,TArray<FProcMeshTangent>(),false);
 Park->SetMaterial(1,Lit);
 if(Atlas){
  UMaterial* Fabric=NewObject<UMaterial>(GetTransientPackage(),NAME_None,RF_Transient);
  Fabric->TwoSided=true;
  auto* Sample=NewObject<UMaterialExpressionTextureSample>(Fabric);
  Sample->Texture=Atlas;
  Fabric->GetExpressionCollection().AddExpression(Sample);
  Fabric->GetEditorOnlyData()->EmissiveColor.Connect(0,Sample);
  Fabric->PreEditChange(nullptr);Fabric->PostEditChange();
  Park->CreateMeshSection(2,P,KitI,N,KitUV,C,TArray<FProcMeshTangent>(),false);
  Park->SetMaterial(2,Fabric);
 }
 for(auto& Panel:ServiceDoors)Panel->SetMaterial(0,Lit);
 HomePanel->SetMaterial(0,Lit);AwayPanel->SetMaterial(0,Lit);
 IceDoor->SetMaterial(0,Lit);
#endif
 UE_LOG(LogTemp,Display,TEXT("SKA PARK READY: %d vertices %d colliders"),Num,Count);
}

bool AEmberPawn::MaskedInput() const
{
 return ActiveTerminal || bJournalOpen || (Mascot && Mascot->LocksInput());
}
void AEmberPawn::Kick()
{
 if(MaskedInput() || KickTime > 0 || !GetCharacterMovement()->IsMovingOnGround() || Vaulting || OnWall || RollTime > 0) return;
 KickTime=.66f;
 bKickContact=false;
 SetActorRotation(FRotator(0,GetControlRotation().Yaw,0));
 GetCharacterMovement()->StopMovementImmediately();
}
void AEmberPawn::QuestJournal()
{
 if(ActiveTerminal || (Mascot && Mascot->LocksInput()))return;
 bJournalOpen=!bJournalOpen;
 if(bJournalOpen)GetCharacterMovement()->StopMovementImmediately();
}
void AEmberPawn::QuestChoice0(){ChooseQuest(0);}
void AEmberPawn::QuestChoice1(){ChooseQuest(1);}
void AEmberPawn::QuestChoice2(){ChooseQuest(2);}
void AEmberPawn::ChooseQuest(int32 Choice)
{
 if(!Mascot || !Mascot->IsDialogue()) return;
 const bool WasAccepted=Mascot->bAccepted;
 Mascot->Answer(Choice);
 if(!WasAccepted && Mascot->bAccepted)
 {
  Feedback=FString::Printf(TEXT("НОВОЕ ЗАДАНИЕ!   %s   ·   J — журнал"),*Mascot->QuestTitle.ToString());
  MessageT=4.2f;
 }
}
void AEmberPawn::Interact()
{
 if(ActiveTerminal){ExitTerminal();return;}
 if(MaskedInput()||(Mascot&&Mascot->TryTalk(this)))return;
 if(auto* Machine=NearbyMachine()){
  ActiveTerminal=Machine;
  Machine->User=this;
  Machine->ActivateScreen();
  StartPosition=GetActorLocation();StartFacing=GetActorRotation();
  LeavingTerminal=false;TerminalBlend=0;Grip=RequestJump=false;
  GetCharacterMovement()->StopMovementImmediately();
  if(auto* PC=Cast<APlayerController>(Controller)){
   PC->SetIgnoreLookInput(true);PC->SetIgnoreMoveInput(true);
   PC->bShowMouseCursor=true;
   PC->SetInputMode(FInputModeGameAndUI().SetHideCursorDuringCapture(false));
  }
  return;
 }
 if(auto* Lane=NearbyLane()){Lane->Scan(this);return;}
 FVector Pos=GetActorLocation();
 if(TicketState==2&&Pos.Z<245&&FMath::Abs(FMath::Abs(Pos.Y)-2735)<200&&FMath::Abs(FMath::Abs(Pos.X-14400)-1195)<200){
  int32 Id=(Pos.Y<0?2:0)+((Pos.X>14400)==(Pos.Y>0)?1:0);
  double Dist=FVector2D(FMath::Abs(Pos.Y)-2200,FMath::Abs(Pos.X-14400)-600).Size();
  if(!ServiceOpen[Id]||FMath::Abs(Dist-800)>70)ServiceOpen[Id]=!ServiceOpen[Id];
  return;
 }
 if(TicketState==2&&FMath::Abs(Pos.X-12842)<132&&FMath::Abs(FMath::Abs(Pos.Y)-318)<126){
  bool& Open=Pos.Y>0?HomeOpen:AwayOpen;
  if(!Open||FMath::Abs(Pos.X-12842)>48)Open=!Open;
  return;
 }
 if(TicketState==2&&FMath::Abs(Pos.X-12989)<235&&FMath::Abs(Pos.Y)<190){
  if(FMath::Abs(Pos.X-12989)>56)IceOpen=!IceOpen;
  return;
 }
 if(FMath::Abs(Pos.X-8400)<360&&FMath::Abs(Pos.Y)<290&&(!OpenGate||FMath::Abs(Pos.X-8400)>65))OpenGate=!OpenGate;
}
void AEmberPawn::UpdatePark(float Dt)
{
 if(GateBlock){
  const FVector Pos=GetActorLocation();
  if(FMath::Abs(Pos.X-8400)<56&&FMath::Abs(Pos.Y)<234)OpenGate=true;
  if(IceSlide>.94f&&FMath::Abs(Pos.X-12989)<52&&FMath::Abs(Pos.Y)<130)IceOpen=true;
  for(int32 n=0;n<ServiceDoors.Num();++n){
   ServiceT[n]=FMath::FInterpConstantTo(ServiceT[n],ServiceOpen[n]?1.f:0.f,Dt,.83f);
   ServiceDoors[n]->SetRelativeLocation(FVector(0,0,315*ServiceT[n]));
  }
  for(int32 n=0;n<ServiceBlocks.Num();++n)ServiceBlocks[n]->SetCollisionEnabled(ServiceT[ServiceIds[n]]>.87f?ECollisionEnabled::NoCollision:ECollisionEnabled::QueryAndPhysics);
  auto SlideBench=[&](UProceduralMeshComponent* Panel,UBoxComponent* Block,float& T,bool& Open,float Side){
   if(T>.93f&&FMath::Abs(Pos.X-12842)<48&&FMath::Abs(Pos.Y-318*Side)<125)Open=true;
   T=FMath::FInterpConstantTo(T,Open?1.f:0.f,Dt,2.f);
   Panel->SetRelativeLocation(FVector(-18*T,Side*200*T,0));
   Block->SetCollisionEnabled(T>.93f?ECollisionEnabled::NoCollision:ECollisionEnabled::QueryAndPhysics);
  };
  SlideBench(HomePanel,HomeBlock,HomeT,HomeOpen,1);
  SlideBench(AwayPanel,AwayBlock,AwayT,AwayOpen,-1);
  IceSlide=FMath::FInterpConstantTo(IceSlide,IceOpen?1.f:0.f,Dt,1.65f);
  IceDoor->SetRelativeLocation(FVector(0,212*IceSlide,0));
  IceBlock->SetCollisionEnabled(IceSlide>.94f?ECollisionEnabled::NoCollision:ECollisionEnabled::QueryAndPhysics);
  GateT=FMath::FInterpConstantTo(GateT,OpenGate?1.f:0.f,Dt,1.6f);
  LeftDoor->SetRelativeLocation(FVector(0,-195*GateT,0));RightDoor->SetRelativeLocation(FVector(0,195*GateT,0));
  GateBlock->SetCollisionEnabled(GateT>.65f?ECollisionEnabled::NoCollision:ECollisionEnabled::QueryAndPhysics);
 }
 auto* Move=GetCharacterMovement();
 const FVector Here=GetActorLocation();
 if(Here.Z<-500||FMath::Abs(Here.Y)>9600||Here.X<-2900||Here.X>21800){SetActorLocation(FVector(-2200,0,88));Move->StopMovementImmediately();return;}
 Energy=FMath::Clamp(Energy+Dt*(OnWall?-.19f:Fast&&GetVelocity().Size2D()>285?-.083f:.16f),0.f,1.f);
 if(Energy<=0)Fatigued=true;
 if(Energy>.24f)Fatigued=false;
 Move->MaxWalkSpeed=Fast&&!Fatigued?912.f:428.8f;
 WalkTime+=Dt;MessageT=FMath::Max(0.f,MessageT-Dt);
 for(int32 j=0;j<Crowd.Num();j++){
  int32 Id=j/5,Part=j%5;
  float A=WalkTime*(.35f+.046f*(Id%3))+3.1f*Id;
  float Step=FMath::Sin(WalkTime*(5.2f+.22f*(Id%3))+Id);
  float Swing=(Part==1||Part==4)?Step:Part==0?0.f:-Step;
  Crowd[j]->SetRelativeLocationAndRotation(CrowdRest[j]+FVector(325*FMath::Sin(A),12*FMath::Sin(2*A),3*FMath::Abs(Step)),FRotator(Swing*18,0,0));
 }
 if(Move->IsFalling())FallHeight=FMath::Max(Here.Z,FallHeight);
 else{
  if(Move->IsMovingOnGround()&&FallHeight-Here.Z>130&&!Vaulting&&!OnWall)RollTime=.9f;
  FallHeight=Here.Z;
 }
 if(RollTime>0){
  RollTime=FMath::Max(0.f,RollTime-Dt);
  Move->StopMovementImmediately();
  RequestJump=false;
  AddActorWorldOffset(GetActorForwardVector()*(266.f*FMath::Sin(PI*RollTime/.9f)*Dt),true);
  return;
 }
 if(Vaulting){
  Move->StopMovementImmediately();
  VaultT=FMath::Min(1.f,VaultT+Dt/VaultDuration);
  const double T=VaultT;
  auto Ease=[](double A){A=FMath::Clamp(A,0.,1.);return A*A*(3.-2.*A);};
  const double Progress=Ease((T-.29)/.71);
  FVector Next=FMath::Lerp(VaultOrigin,VaultEnd,Progress)+VaultReach*Ease(T/.26)*(1.-Progress);
  const double Contact=VaultTop+48.,Peak=VaultTop+90.;
  Next.Z=7.*FMath::Exp(-FMath::Square((T-.446)/.085))+VaultOrigin.Z+(Contact-VaultOrigin.Z)*Ease(T/.32)+(Peak-Contact)*Ease((T-.37)/.35)+(VaultEnd.Z-Peak)*Ease((T-.72)/.28);
  SetActorLocation(Next,false);
  if(T>=1.){Vaulting=false;Move->SetMovementMode(MOVE_Falling);}
  return;
 }
 if((Grip||RequestJump)&&!OnWall){
  FVector Facing=GetActorForwardVector();
  FHitResult Hit;
  const FVector Start=Here-FVector(0,0,53);
  const FCollisionQueryParams Params(NAME_None,false,this);
  if(UpInput>.05f&&GetWorld()->LineTraceSingleByChannel(Hit,Start,Start+Facing*92,ECC_Visibility,Params)&&Hit.GetComponent()&&Hit.GetComponent()->ComponentHasTag(TEXT("Parkour"))){
   auto* Target=CastChecked<UBoxComponent>(Hit.GetComponent());
   const FVector Half=Target->GetScaledBoxExtent();
   const double Top=Target->GetComponentLocation().Z+Half.Z;
   const double Diff=Top-Here.Z+83;
   const FVector Inward=-Hit.ImpactNormal.GetSafeNormal2D();
   if(Diff>32&&Diff<=165.01&&Move->IsMovingOnGround()&&FVector::DotProduct(Facing,Inward)>.53){
    const double Depth=2.*(FMath::Abs(Inward.X)>.5?Half.X:Half.Y);
    const bool Narrow=Depth<=126;
    FVector Goal=Hit.ImpactPoint+Inward*(Narrow?Depth+54.:FMath::Min(87.,Depth*.5));
    Goal.Z=Top+85.;
    FHitResult FloorHit;
    if(Narrow){
     if(!GetWorld()->LineTraceSingleByChannel(FloorHit,Goal,Goal-FVector(0,0,Diff+140),ECC_Visibility,Params))return;
     Goal.Z=FloorHit.ImpactPoint.Z+85.;
    }
    const FCollisionShape Shape=FCollisionShape::MakeCapsule(36,82);
    if(Goal.Z>=Here.Z-34&&Goal.Z<=Top+87&&!GetWorld()->OverlapBlockingTestByChannel(Goal,FQuat::Identity,ECC_Pawn,Shape,Params)){
     RequestJump=false;Vaulting=true;VaultT=0;VaultTop=Top;VaultOrigin=Here;VaultEnd=Goal;
     VaultReach=Hit.ImpactPoint-Here-Inward*49.;VaultReach.Z=0;
     VaultDuration=(Fast?.53f:.69f)+float(Diff)*.0015f+(Narrow?.11f:0.f);
     StopJumping();Move->StopMovementImmediately();Move->SetMovementMode(MOVE_Flying);
     SetActorRotation(Inward.Rotation());return;
    }
   }
   if(Diff>165.01&&!Fatigued&&Grip){
    RequestJump=false;
    if(Hit.Distance<56){SurfaceTop=Top;WallNormal=-Inward;OnWall=true;Move->SetMovementMode(MOVE_Flying);}
   }
  }
  if(RequestJump){RequestJump=false;Jump();}
 }
 if(OnWall){
  if(!Grip||Fatigued){Move->SetMovementMode(MOVE_Falling);OnWall=false;return;}
  Move->StopMovementImmediately();
  FVector Delta=FVector(0,0,UpInput*215)+FVector(WallNormal.Y,-WallNormal.X,0)*AcrossInput*160;
  if(Here.Z-83>=SurfaceTop-37&&UpInput>0){
   FVector Next=Here-WallNormal*120;Next.Z=SurfaceTop+85;
   SetActorLocation(Next);Move->SetMovementMode(MOVE_Falling);OnWall=false;
  }else if(UpInput<0&&Move->CurrentFloor.IsWalkableFloor()){OnWall=false;Move->SetMovementMode(MOVE_Walking);}
  else AddActorWorldOffset(Delta*Dt,true);
 }
}

void AEmberPawn::Grab(){if(!MaskedInput()&&KickTime<=0&&!Vaulting){Grip=true;RequestJump=true;}}
void AEmberPawn::ReleaseGrip(){Grip=false;StopJumping();}

void AEmberHUD::DrawHUD()
{
 Super::DrawHUD();
 auto* PC=GetOwningPlayerController();
 auto* Hero=PC?Cast<AEmberPawn>(PC->GetPawn()):nullptr;
 if(!Hero||!Canvas||Hero->ActiveTerminal)return;
 const float W=Canvas->SizeX,H=Canvas->SizeY;
 const float Scale=FMath::Clamp(W/1440.f,.75f,1.8f);
 const FLinearColor Ink(.008f,.017f,.034f,.88f),Gold(1.f,.46f,.06f,1.f);
 DrawRect(Ink,.035f*W,.05f*H,224*Scale,41*Scale);
 DrawRect(Gold,.035f*W,.05f*H,5*Scale,41*Scale);
 DrawRect(FLinearColor(.97f,.057f,.032f,1),.035f*W+14*Scale,.05f*H+9*Scale,201*Scale,10*Scale);
 DrawRect(FLinearColor(.025f,.59f,.86f,1),.035f*W+14*Scale,.05f*H+25*Scale,201*Scale*Hero->Energy,7*Scale);

 if(Hero->bJournalOpen || (Hero->Mascot && Hero->Mascot->IsDialogue()))
 {
  const float X=W*.12f,Y=H*.65f,Width=W*.76f;
  DrawRect(Ink,X,Y,Width,H*.28f);
  DrawRect(Gold,X,Y,4,H*.28f);
  auto Line=[&](const FString& Text,float Offset,const FLinearColor& Color){
   DrawText(Text,Color,X+24*Scale,Y+Offset*Scale,nullptr,Scale*1.23f);
  };
  if(Hero->bJournalOpen)
  {
   Line(TEXT("ЖУРНАЛ ЗАДАНИЙ"),12,Gold);
   Line(Hero->Mascot && Hero->Mascot->bAccepted?Hero->Mascot->QuestTitle.ToString():TEXT("Активных заданий пока нет"),52,FLinearColor::White);
   if(Hero->Mascot && Hero->Mascot->bAccepted)Line(Hero->Mascot->Objective.ToString(),82,FLinearColor::White);
   Line(TEXT("J   Закрыть"),128,FLinearColor::White);
  }
  else
  {
   Line(TEXT("???"),12,Gold);
   Line(Hero->Mascot->bAccepted?TEXT("Я буду здесь. Ещё поговорим."):Hero->Mascot->Opening.ToString(),47,FLinearColor::White);
   for(int32 I=0;I<Hero->Mascot->Answers.Num() && I<3;I++)
    if(!Hero->Mascot->bAccepted || I==2)
     Line(FString::Printf(TEXT("%d   %s"),I+1,*Hero->Mascot->Answers[I].ToString()),82+30*I,FLinearColor::White);
  }
  return;
 }
 FVector Pos=Hero->GetActorLocation();
 FString Hint=TEXT("WASD   Ходьба     Shift   Бег     F   Пинок     J   Журнал");
 if(Hero->MessageT>0)Hint=Hero->Feedback;
 else if(Hero->NearbyMachine())Hint=TEXT("[E] — Воспользоваться терминалом");
 else if(Hero->NearbyLane())Hint=TEXT("[E] — Приложить билет к турникету");
 else if(Hero->TicketState==2&&Pos.Z<245&&FMath::Abs(FMath::Abs(Pos.Y)-2735)<200&&FMath::Abs(FMath::Abs(Pos.X-14400)-1195)<200)
  Hint=TEXT("E   Ворота для заливочной машины");
 else if(Hero->TicketState==2&&FMath::Abs(Pos.X-12842)<132&&FMath::Abs(FMath::Abs(Pos.Y)-318)<126)
  Hint=Pos.Y>0?TEXT("E   Скамейка хозяев"):TEXT("E   Скамейка гостей");
 else if(Hero->TicketState==2&&FMath::Abs(Pos.X-12989)<235&&FMath::Abs(Pos.Y)<190)
  Hint=Hero->IceOpen?TEXT("E   Закрыть калитку"):TEXT("E   Открыть калитку на лёд");
 else if(FMath::Abs(Pos.X-8400)<360&&FMath::Abs(Pos.Y)<290)
   Hint=Hero->OpenGate?TEXT("E   Закрыть двери"):TEXT("E   Открыть двери");
 else if(Hero->Vaulting)Hint=TEXT("Паркур");
 else if(Hero->OnWall)Hint=TEXT("WASD   Лазание     Отпусти пробел для спуска");
 else if(Pos.Z>910&&Pos.Y<-1660)Hint=TEXT("Верхняя площадка   /   8,5 м");
 else if(Pos.Y<-520&&Pos.X>1100&&Pos.X<3600)Hint=TEXT("W + Пробел   Подъём по оранжевым меткам");
 else if(Pos.X>10900&&Pos.X<11800&&Hero->TicketState==2)Hint=TEXT("Сектор 101   •   Прямо ко льду, по бокам наверх");
 float TW=0,TH=0;
 GetTextSize(Hint,TW,TH,nullptr,Scale*1.22f);
 DrawRect(Ink,.035f*W,H*.911f,TW+28*Scale,TH+16*Scale);
 DrawText(Hint,FLinearColor::White,.035f*W+14*Scale,H*.911f+8*Scale,nullptr,Scale*1.22f);
}
