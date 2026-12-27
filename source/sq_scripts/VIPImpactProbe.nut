print("[VIPI037] 037 gravity crate native break experiment; 2.5s stun and existing KO rules preserved\n");
function VIPI032State(o)
{
 local a="?",m="?",ko="?",hp="?",b="?",aw="?",f="?",p="?",team="?";
 try{a=AI.GetAlertLevel(o);}catch(e){}
 try{m=Property.Get(o,"AI_Mode","");}catch(e){}
 try{ko=Object.HasMetaProperty(o,"M-KnockedOut");}catch(e){}
 try{hp=Property.Get(o,"HitPoints","");}catch(e){}
 try{b=Property.Get(o,"AI","Behavior set");}catch(e){}
 try{team=Property.Get(o,"AI_Team","");}catch(e){}
 try{p=Object.Position(o);f=Object.Facing(o);}catch(e){}
 try{local k=LinkTools.LinkKindNamed("AIAwareness"),pl=Object.Named("Player");if(k&&pl)aw=Link.AnyExist(k,o,pl);}catch(e){}
 local cap="?";
 try{if(Property.Possessed(o,"AI_AlertCap"))cap=Property.Get(o,"AI_AlertCap","Min level")+"/"+Property.Get(o,"AI_AlertCap","Max level")+"/"+Property.PossessedSimple(o,"AI_AlertCap");}catch(e){}
 return "cap="+cap+" alert="+a+" mode="+m+" ko="+ko+" hp="+hp+" behavior="+b+" team="+team+" awarenessLink="+aw+" pos="+p+" facing="+f;
}
function VIPI032PlayerState()
{
 local p=Object.Named("Player"),w="?",bow="?",pos="?",f="?";
 try{pos=Object.Position(p);f=Object.Facing(p);}catch(e){}
 try{local k=LinkTools.LinkKindNamed("CurWeapon");if(k&&p){w="none";foreach(id in Link.GetAll(k,p,0)){local l=sLink();l.LinkGet(id);w=l.dest+":"+Object.GetName(Object.Archetype(l.dest));}}}catch(e){}
 try{bow=Bow.IsEquipped();}catch(e){}
 return "player="+p+" weapon="+w+" bow="+bow+" playerPos="+pos+" playerFacing="+f;
}
function VIPI032HeavyRock(o)
{
 try{
  local rock=Object.Named("rock");
  return o>0&&Object.Exists(o)&&rock&&Object.InheritsFrom(o,rock)&&Property.Get(o,"PhysAttr","Mass")>=100.0;
 }catch(e){return false;}
}
VIPI032BagByObject <- {};
VIPI032BagByLink <- {};
function VIPI032BagRelease(o)
{
 try{
  local bag=Object.Named("Sandbag"),ko=Object.Named("Knockout");
  if(!bag||!Object.Exists(o)||!Object.InheritsFrom(o,bag))return;
  local rec={id=o,at=Engine.SimTime(),pos=Object.Position(o),speed=-1.0,vel=vector(0),active=true};
  if(o in VIPI032BagByObject)VIPI032BagByObject[o].active=false;
  VIPI032BagByObject[o]<-rec;
  try{
   foreach(l in Link.GetAll(0,o,0)){
    local d=sLink();
    if(d.LinkGet(l)&&d.source==o&&d.dest==ko){
     VIPI032BagByLink[l]<-rec;
     print("[VIPI037] BAG SOURCE CACHE id="+o+" link="+l+" flavor="+d.flavor+"\n");
    }
   }
  }catch(e){print("[VIPI037] BAG SOURCE CACHE ERROR "+e+"\n");}
  print("[VIPI037] BAG RELEASE TRACE id="+o+" t="+rec.at+" pos="+rec.pos+"\n");
 }catch(e){print("[VIPI037] BAG RELEASE ERROR "+e+"\n");}
}
function VIPI032CorrelateBag(victim,source,intensity)
{
 // Native source links can disappear before Squirrel receives the stimulus.
 // Require native high intensity, one recent release, and position evidence.
 // Never use this fallback for the ordinary BJ or synthetic impact stimulus.
 if(source<=0||intensity<0.5)return null;
 local now=Engine.SimTime(),p=Object.Position(victim),matches=[];
 foreach(id,rec in VIPI032BagByObject){
  local age=now-rec.at;
  if(!rec.active||age<0||age>1500)continue;
  local live=Object.Exists(id),delta=p-rec.pos,flat=vector(delta.x,delta.y,0).Length();
  local fall=rec.pos.z-p.z-2.0,kind=0;
  if(rec.speed>=0.0&&rec.speed<=5.0&&age>=250&&fall>=6.0&&flat<=7.0)kind=2;
  else if(age<250||rec.speed>5.0){
   local travel=rec.speed>5.0?rec.speed*age/1000.0:0.0;
   if(flat<=travel+4.0&&fall>= -5.0&&fall<=travel+5.0){
    if(rec.speed>5.0&&flat>3.5){
     local v=vector(rec.vel.x,rec.vel.y,0),d=vector(delta.x,delta.y,0);
     if(v.Length()>1.0&&v.GetNormalized().Dot(d.GetNormalized())>=0.6)kind=5;
    }else kind=5;
   }
  }
  if(!kind)continue;
  if(live){try{local q=Object.Position(id)-p;if(vector(q.x,q.y,0).Length()>4.0||q.z< -3.0||q.z>6.0)continue;}catch(e){continue;}}
  matches.append({rec=rec,code=kind});
 }
 if(matches.len()!=1){print("[VIPI037] BAG CORRELATION REJECT victim="+victim+" link="+source+" candidates="+matches.len()+"\n");return null;}
 local match=matches[0];
 print("[VIPI037] BAG CORRELATED victim="+victim+" bag="+match.rec.id+" code="+match.code+" link="+source+" age="+(now-match.rec.at)+" initial="+match.rec.speed+"\n");
 return match;
}
function VIPI032BagNative(victim,source,intensity)
{
 local rec=null,bag=Object.Named("Sandbag"),src=0,linksrc=0,linkdest=0,flavor=0;
 try{
  local d=sLink();
  local found=false;if(source){try{found=d.LinkGet(source);}catch(e){}if(!found){try{LinkTools.LinkGet(source,d);found=d.source!=0;}catch(e){}}}if(found){
   linksrc=d.source;linkdest=d.dest;flavor=d.flavor;
   if(bag&&linksrc>0&&Object.Exists(linksrc)&&Object.InheritsFrom(linksrc,bag))src=linksrc;
  }
 }catch(e){}
 if(src!=0&&(src in VIPI032BagByObject))rec=VIPI032BagByObject[src];
 if(rec==null&&(source in VIPI032BagByLink)){
  local cached=VIPI032BagByLink[source],cachedAge=Engine.SimTime()-cached.at;
  if(cached.active&&cachedAge>=0&&cachedAge<=5000&&(src==0||src==cached.id)&&(linksrc==0||linksrc==cached.id)){rec=cached;src=cached.id;}
 }
 if(src==0&&linksrc==0){
  local candidate=VIPI032CorrelateBag(victim,source,intensity);
  if(candidate!=null){candidate.rec.active=false;return {id=candidate.rec.id,code=candidate.code};}
 }
 if(src==0){print("[VIPI037] NATIVE KO SOURCE UNRESOLVED victim="+victim+" link="+source+" from="+linksrc+" to="+linkdest+" flavor="+flavor+"\n");return null;}
 local code=7,age=-1,fall=0.0,speed=-1.0;
 if(rec!=null&&rec.active){
  age=Engine.SimTime()-rec.at;speed=rec.speed;
  local endz=Object.Position(victim).z+2.0;
  if(Object.Exists(src)){try{endz=Object.Position(src).z;}catch(e){}}
  fall=rec.pos.z-endz;
  if(age>=0&&age<=5000){
   if(age<250||speed>5.0)code=5;
   else if(speed>=0.0&&speed<=5.0&&fall>=6.0)code=2;
  }
 }
 print("[VIPI037] NATIVE BAG CLASS victim="+victim+" bag="+src+" link="+source+" code="+code+" releaseAge="+age+" initial="+speed+" fall="+fall+"\n");
 if(rec!=null)rec.active=false;return {id=src,code=code};
}
class VIPImpactObjectProbe extends SqRootScript
{
 function Desc(o)
 {
  try { if(o>0&&Object.Exists(o))return Object.GetName(Object.Archetype(o)); }catch(e){}
  return "?";
 }
 function HP(o)
 {
  try { if(o>0&&Object.Exists(o)&&Property.Possessed(o,"HitPoints"))return Property.Get(o,"HitPoints",""); }catch(e){}
  return "?";
 }
 function EligibleObject()
 {
  try{
   local creature=Object.Named("Creature"),projectile=Object.Named("Projectile");
   return self>0&&self!=Object.Named("Player")&&(!creature||!Object.InheritsFrom(self,creature))&&(!projectile||!Object.InheritsFrom(self,projectile));
  }catch(e){return false;}
 }
 function Subscribe()
 {
  try{
   if(!EligibleObject()||!Physics.HasPhysics(self))return;
   local r=Physics.SubscribeMsg(self,1);
   print("[VIPI037] SUBSCRIBE id="+self+" arch="+Desc(self)+" ret="+r+"\n");
  }catch(e){print("[VIPI037] SUBSCRIBE ERROR id="+self+" "+e+"\n");}
 }
 function OnBeginScript(){if(IsDataSet("VIPI032Released"))Subscribe();}
 function OnPhysMadePhysical(){if(IsDataSet("VIPI032Released")||IsDataSet("VIPI032Touched"))Subscribe();}
 function OnFrobWorldEnd()
 {
  try{
   if(!EligibleObject()||message().Frobber!=Object.Named("Player"))return;
   SetData("VIPI032Touched",Engine.SimTime());
   Subscribe();
   print("[VIPI037] PLAYER FROB id="+self+" arch="+Desc(self)+" pos="+Object.Position(self)+"\n");
  }catch(e){print("[VIPI037] FROB ERROR "+e+"\n");}
 }
 function OnContained()
 {
  try{
   if(!EligibleObject()||message().container!=Object.Named("Player"))return;
   SetData("VIPI032Touched",Engine.SimTime());
   if(message().event==2){foreach(k in ["VIPI037GravityVictim","VIPI037BreakPending"]){if(IsDataSet(k))ClearData(k);}if(self in VIPI032BagByObject)VIPI032BagByObject[self].active=false;foreach(k in ["VIPI032Released","VIPI032Reacted","VIPI032NoisePending","VIPI032ReleaseSpeed","VIPI032ReleasePos"]){if(IsDataSet(k))ClearData(k);}}
   if(message().event==3){foreach(k in ["VIPI037GravityVictim","VIPI037BreakPending"]){if(IsDataSet(k))ClearData(k);}VIPI032BagRelease(self);if(IsDataSet("VIPI032Reacted"))ClearData("VIPI032Reacted");SetData("VIPI032Released",Engine.SimTime());foreach(k in ["VIPI032ReleaseSpeed","VIPI032ReleasePos"]){if(IsDataSet(k))ClearData(k);}Subscribe();SetOneShotTimer("VIPI032Velocity",0.05);SetOneShotTimer("VIPI032Resub",0.02);}
   print("[VIPI037] PLAYER CONTAINED id="+self+" arch="+Desc(self)+" event="+message().event+"\n");
  }catch(e){print("[VIPI037] CONTAINED ERROR "+e+"\n");}
 }
  function OnVIPI037GravityBreak()
 {
  try{
   local victim=message().from,now=Engine.SimTime(),age=now-message().data2;
   if(victim!=message().data||age<0||age>500||!Object.Exists(victim)||!Object.HasMetaProperty(victim,"M-KnockedOut")||HP(victim)<=0)return;
   if(!IsDataSet("VIPI037GravityVictim")||GetData("VIPI037GravityVictim")!=victim||!IsDataSet("VIPI032Released")||!IsDataSet("VIPI032Reacted"))return;
   if(IsDataSet("VIPI037BreakPending"))return;
   SetData("VIPI037BreakPending",victim);
   SetOneShotTimer("VIPI037Break",0.15);
   print("[VIPI037] GRAVITY CRATE BREAK QUEUED object="+self+" victim="+victim+"\n");
  }catch(e){print("[VIPI037] GRAVITY BREAK REQUEST ERROR "+e+"\n");}
 }
 function BreakGravityCrate()
 {
  try{
   if(!IsDataSet("VIPI037BreakPending"))return;
   local victim=GetData("VIPI037BreakPending");ClearData("VIPI037BreakPending");
   local crate=Object.Named("Crate"),pl=Object.Named("Player");
   if(!Object.Exists(self)||!crate||!Object.InheritsFrom(self,crate)||!pl||!IsDataSet("VIPI037GravityVictim")||GetData("VIPI037GravityVictim")!=victim||!IsDataSet("VIPI032Released")||!IsDataSet("VIPI032Reacted"))return;
   ClearData("VIPI037GravityVictim");
   if(!Object.Exists(victim)||!Object.HasMetaProperty(victim,"M-KnockedOut")||HP(victim)<=0||Link.AnyExist("Contains",pl,self))return;
   local hp=HP(self),kind=Object.Named("BashStim");
   if(typeof hp!="integer"||hp<=0||!kind){print("[VIPI037] GRAVITY CRATE BREAK SKIP object="+self+" hp="+hp+" kind="+kind+"\n");return;}
   print("[VIPI037] GRAVITY CRATE BREAK NATIVE object="+self+" victim="+victim+" hp="+hp+"\n");
   // Use native damage and destruction (including native flinders and sound), never Object.Destroy.
   local result=Damage.Damage(self,pl,hp,kind);
   print("[VIPI037] GRAVITY CRATE BREAK RESULT object="+self+" ret="+result+" exists="+Object.Exists(self)+"\n");
  }catch(e){print("[VIPI037] GRAVITY CRATE BREAK ERROR "+e+"\n");}
 }
 function OnVIPI032KONoise()
 {
  try{
   local victim=message().from;
   if(!Object.Exists(victim)||!Object.HasMetaProperty(victim,"M-KnockedOut")||!IsDataSet("VIPI032Released")||!IsDataSet("VIPI032Reacted"))return;
   if(IsDataSet("VIPI032NoisePending"))return;
   SetData("VIPI032NoisePending",Engine.SimTime());
   SetOneShotTimer("VIPI032NoiseFallback",0.35);
  }catch(e){print("[VIPI037] NOISE REQUEST ERROR "+e+"\n");}
 }
 function PlayKONoise(route)
 {
  if(!IsDataSet("VIPI032NoisePending"))return;
  local age=Engine.SimTime()-GetData("VIPI032NoisePending");ClearData("VIPI032NoisePending");
  try{
   if(age<0||age>1000||!Physics.HasPhysics(self))return;
   local hammer=Object.Named("Hammers"),name=VIPI032HeavyRock(self)?"land_rock_p":((hammer&&Object.InheritsFrom(self,hammer))?"land_metal_p":"land_wood_p");
   local schema=Object.Named(name);
   if(!schema){print("[VIPI037] KO NOISE MISSING schema="+name+"\n");return;}
   local pos=Object.Position(self),ok=Sound.PlaySchemaAtObject(self,schema,self);
   print("[VIPI037] KO NOISE t="+Engine.SimTime()+" object="+self+" schema="+name+" route="+route+" ret="+ok+" pos="+pos+"\n");
  }catch(e){print("[VIPI037] KO NOISE ERROR "+e+"\n");}
 }
 function OnPhysCollision()
 {
  try{
   local o=message().collObj,ai=false,now=Engine.SimTime();
   if(message().collType==1&&IsDataSet("VIPI032NoisePending"))SetOneShotTimer("VIPI032NoiseGround",0.01);
   if(o>0&&Object.Exists(o))ai=Property.Possessed(o,"AI");
   local age=IsDataSet("VIPI032Touched")?now-GetData("VIPI032Touched"):-1;
   if(!ai&&(age<0||age>5000))return;
   local v=vector(0),r="?",mass="?";try{r=Physics.GetVelocity(self,v);}catch(e){}
   try{mass=Property.Get(self,"PhysAttr","Mass");}catch(e){}
   print("[VIPI037] COLLISION t="+now+" id="+self+" arch="+Desc(self)+" other="+o+" otherArch="+Desc(o)+" ai="+ai+" hp="+HP(o)+" collType="+message().collType+" momentum="+message().collMomentum+" speed="+v.Length()+" velocityRet="+r+" mass="+mass+" submod="+message().Submod+" otherSubmod="+message().collSubmod+" point="+message().collPt+" touchAge="+age+"\n");
   if(ai&&message().collType==2&&IsDataSet("VIPI032Released")&&!IsDataSet("VIPI032Reacted")&&v.Length()>=8.0){
    local dt=now-GetData("VIPI032Released");
    if(dt>=0&&dt<=5000&&o!=Object.Named("Player")){
     local h=Object.Named("Human");
     if(EligibleObject()&&typeof HP(o)=="integer"&&HP(o)>0&&!Object.HasMetaProperty(o,"M-KnockedOut")){
      SetData("VIPI032Reacted",1);
      print("[VIPI037] REQUEST ALERT object="+self+" target="+o+" speed="+v.Length()+" releaseAge="+dt+"\n");
      local f=Object.ObjectToWorld(o,vector(1,0,0))-Object.Position(o);
      local flat=vector(v.x,v.y,0),forward=vector(f.x,f.y,0),rear=-2.0;
      if(flat.Length()>0.1&&forward.Length()>0.1)rear=flat.GetNormalized().Dot(forward.GetNormalized());
      local crate=Object.Named("Crate"),hammer=Object.Named("Hammers"),sandbag=Object.Named("Sandbag");
      local isCrate=crate&&Object.InheritsFrom(self,crate),isHammer=hammer&&Object.InheritsFrom(self,hammer),isSandbag=sandbag&&Object.InheritsFrom(self,sandbag);
            local isRock=VIPI032HeavyRock(self);
      local vertical=v.z<0.0&&(-v.z/v.Length())>=0.7;
      local overhead=(isCrate||isSandbag)&&v.z<= -18.0&&vertical;
      if(isRock)print("[VIPI037] HEAVY ROCK object="+self+" mass="+mass+" vertical="+vertical+"\n");
      local minKO=isRock?16.0:(isHammer?22.0:(isSandbag&&!overhead?18.0:24.0)); local eligible=h&&Object.InheritsFrom(o,h)&&(isCrate||isHammer||isSandbag||isRock)&&v.Length()>=minKO&&((rear>=0.5&&(!isRock||!vertical))||overhead);
      print("[VIPI037] DIRECTION t="+now+" target="+o+" rearDot="+rear+" overhead="+overhead+" minKO="+minKO+" speed="+v.Length()+" koCandidate="+eligible+" velocity="+v+"\n");

      local initial=IsDataSet("VIPI032ReleaseSpeed")?GetData("VIPI032ReleaseSpeed"):-1.0;
      local fall=IsDataSet("VIPI032ReleasePos")?GetData("VIPI032ReleasePos").z-Object.Position(self).z:0.0;
      local gravity=(eligible||isSandbag)&&overhead&&initial>=0.0&&initial<=5.0&&fall>=6.0&&dt>=250;
      print("[VIPI037] GRAVITY CLASSIFY object="+self+" victim="+o+" gravity="+gravity+" initial="+initial+" fall="+fall+" age="+dt+"\n");
      // Sandbags can disappear on their native impact. Capture the source while it exists.
      if(isSandbag){
       SendMessage(o,"VIPI032SandImpact",self,eligible?-v.Length():v.Length(),now);
       SendMessage(o,"VIPI032Incoming",self,v,now);
       if(gravity)SendMessage(o,"VIPI032Gravity",self,1,now);
      }else{
       PostMessage(o,"VIPI032Impact",self,eligible?-v.Length():v.Length(),now);
       PostMessage(o,"VIPI032Incoming",self,v,now);
       if(gravity){if(isCrate)SetData("VIPI037GravityVictim",o);PostMessage(o,"VIPI032Gravity",self,1,now);}
      }
     }
    }
   }
   if(ai&&age>=0&&age<=10000&&v.Length()>1.0){print("[VIPI037] IMPACT STATE t="+now+" object="+self+" victim="+o+" velocity="+v+" normal="+message().collNormal+" "+VIPI032State(o)+" "+VIPI032PlayerState()+"\n");SetData("VIPI032Target",o);SetOneShotTimer("VIPI032PostHit",0.1);}
  }catch(e){print("[VIPI037] COLLISION ERROR id="+self+" "+e+"\n");}
  return 0;
 }
 function OnTimer()
 {
  try{
   if(message().name=="VIPI032NoiseGround"||message().name=="VIPI032NoiseFallback"){PlayKONoise(message().name);return;}
   if(message().name=="VIPI037Break"){BreakGravityCrate();return;}
    if(message().name=="VIPI032Resub"){Subscribe();return;}
   if(message().name=="VIPI032Velocity"){
    local v=vector(0),r=Physics.GetVelocity(self,v);
    if(IsDataSet("VIPI032Released")&&!IsDataSet("VIPI032Reacted")&&Engine.SimTime()-GetData("VIPI032Released")>=0&&Engine.SimTime()-GetData("VIPI032Released")<=200&&Physics.HasPhysics(self)){
     SetData("VIPI032ReleaseSpeed",v.Length());SetData("VIPI032ReleasePos",Object.Position(self));if(self in VIPI032BagByObject){VIPI032BagByObject[self].speed=v.Length();VIPI032BagByObject[self].vel=v;VIPI032BagByObject[self].pos=Object.Position(self);}
    }
    print("[VIPI037] RELEASE VELOCITY id="+self+" arch="+Desc(self)+" speed="+v.Length()+" ret="+r+"\n");
   }else if(message().name=="VIPI032PostHit"&&IsDataSet("VIPI032Target")){
    local o=GetData("VIPI032Target");ClearData("VIPI032Target");
    local vv=vector(0),physical=Physics.HasPhysics(self);if(physical)Physics.GetVelocity(self,vv);
    print("[VIPI037] POST HIT physical="+physical+" speed="+vv.Length()+" id="+self+" target="+o+" hp="+HP(o)+" t="+Engine.SimTime()+" "+VIPI032State(o)+"\n");
   }
  }catch(e){print("[VIPI037] TIMER ERROR "+e+"\n");}
 }
}
class VIPImpactVictimProbe extends SqRootScript
{
 function ValidAI()
 {
  try{return self>0&&Object.Exists(self)&&Property.Possessed(self,"AI")&&Property.Possessed(self,"HitPoints");}catch(e){return false;}
 }
 function NearPlayer()
 {
  try{local p=Object.Named("Player");return p>0&&(Object.Position(self)-Object.Position(p)).Length()<120.0;}catch(e){return false;}
 }
 function Event(label,detail="")
 {
  try{if(!ValidAI())return;print("[VIPI037] "+label+" t="+Engine.SimTime()+" victim="+self+" name="+Object.GetName(self)+" arch="+Object.GetName(Object.Archetype(self))+" "+detail+" "+VIPI032State(self)+" "+VIPI032PlayerState()+"\n");}catch(e){print("[VIPI037] EVENT ERROR "+label+" "+e+"\n");}
 }
 function OnBeginScript()
 {
  if(!ValidAI())return;
  foreach(n in ["Knockout","BashStim","SlashStim","PokeStim","WeaponStim","Concussion"]){
   try{local stim=Object.Named(n);if(stim){local r=ActReact.SubscribeToStimulus(self,stim);if(NearPlayer())print("[VIPI037] STIM SUBSCRIBE id="+self+" name="+n+" ret="+r+"\n");}}catch(e){print("[VIPI037] STIM SUBSCRIBE ERROR name="+n+" "+e+"\n");}
  }
  SetOneShotTimer("VIPI032Observe",0.5);
 }
 function Stim(name)
 {
  try{Event("STIM "+name,"intensity="+message().intensity+" stim="+message().stimulus+" source="+message().source+" sensor="+message().sensor);}catch(e){print("[VIPI037] STIM ERROR "+name+" "+e+"\n");}
 }
 function OnKnockoutStimulus()
 {
  Stim("Knockout");StunDiagSnapshot("native_KO_stimulus");
  try{
   local b=VIPI032BagNative(self,message().source,message().intensity);
      foreach(k in ["VIPI032NativeBagId","VIPI032NativeBagClass","VIPI032NativeBagAt"]){if(IsDataSet(k))ClearData(k);}
   if(b!=null){
    SetData("VIPI032NativeBagId",b.id);SetData("VIPI032NativeBagClass",b.code);SetData("VIPI032NativeBagAt",Engine.SimTime());
    VerifyNativeBag();
   }
  }catch(e){Event("NATIVE BAG TRACE ERROR",""+e);}
 }
 function VerifyNativeBag()
 {
  if(!IsDataSet("VIPI032NativeBagAt"))return;
  local age=Engine.SimTime()-GetData("VIPI032NativeBagAt");
  if(age>=0&&age<=500&&GetProperty("HitPoints")>0){
   if(!Object.HasMetaProperty(self,"M-KnockedOut")){SetOneShotTimer("VIPI032NativeBagVerify",0.05);return;}
   PostMessage(self,"VIPImpactKnockoutConfirmed",GetData("VIPI032NativeBagId"),Engine.SimTime(),GetData("VIPI032NativeBagClass"));
   SetData("VIPI032BagVerifiedAt",Engine.SimTime());Event("NATIVE BAG KO VERIFIED","class="+GetData("VIPI032NativeBagClass"));
  }
  foreach(k in ["VIPI032NativeBagId","VIPI032NativeBagClass","VIPI032NativeBagAt"]){if(IsDataSet(k))ClearData(k);}
 }
 function OnBashStimStimulus(){Stim("BashStim");}
 function OnSlashStimStimulus(){Stim("SlashStim");}
 function OnPokeStimStimulus(){Stim("PokeStim");}
 function OnWeaponStimStimulus(){Stim("WeaponStim");}
 function OnConcussionStimulus(){Stim("Concussion");}
 function OnAlertness(){try{if(NearPlayer())Event("ALERT","old="+message().oldLevel+" new="+message().level);}catch(e){}}
 function OnHighAlert(){try{if(NearPlayer())Event("HIGH ALERT","old="+message().oldLevel+" new="+message().level);}catch(e){}}
 function OnAIModeChange(){try{if(NearPlayer()||message().mode.tointeger()==5)Event("MODE","old="+message().previous_mode+" new="+message().mode);}catch(e){}}
 function FindSafeBJ()
 {
  local p=Object.Named("Player"),arch=Object.Named("Blackjack");
  if(!p||!arch)return 0;
  try{
   foreach(id in Link.GetAll("Contains",p,0)){
    local l=sLink();try{LinkTools.LinkGet(id,l);}catch(e){l.LinkGet(id);}
    local o=l.dest;
    if(o>0&&Object.Exists(o)&&Object.InheritsFrom(o,arch)&&!Physics.HasPhysics(o)&&Link.AnyExist("CulpableFor",p,o))return o;
   }
  }catch(e){print("[VIPI037] BJ LOOKUP ERROR "+e+"\n");}
  return 0;
 }
 function OnVIPI032Impact(){AcceptImpact(false);}
 function OnVIPI032SandImpact(){AcceptImpact(true);}
 function AcceptImpact(sand)
 {
  try{
   Event("IMPACT MESSAGE","source="+message().from+" sand="+sand);
   if(!ValidAI()||GetProperty("HitPoints")<=0||Object.HasMetaProperty(self,"M-KnockedOut"))return;
   local mode=GetProperty("AI_Mode");
   if(mode!=3&&mode!=4)return;
   local src=message().data,age=Engine.SimTime()-message().data3,raw=message().data2;
   if(src!=message().from||age<0||age>500||(raw<0?-raw:raw)<8.0)return;
   if(!Object.Exists(src)||IsDataSet("VIPI032Pending")){Event("IMPACT REJECT","missing source or pending="+src);return;}
   local bag=Object.Named("Sandbag");
   if(sand&&(!bag||!Object.InheritsFrom(src,bag))){Event("IMPACT REJECT","invalid sandbag source="+src);return;}
   if(IsDataSet("VIPI032SandPending"))ClearData("VIPI032SandPending");
   if(sand)SetData("VIPI032SandPending",1);
   Event("IMPACT ACCEPTED","object="+src+" koCandidate="+(raw<0));
   if(IsDataSet("VIPI032GravityPending"))ClearData("VIPI032GravityPending");SetData("VIPI032Pending",src);
   SetData("VIPI032ImpactTime",Engine.SimTime());
   local ko=Object.Named("Knockout"),bj=FindSafeBJ();
   if(raw<0&&!sand&&ko&&bj){
    try{
     StunDiagSnapshot("before_impact_KO");local r=ActReact.Stimulate(self,ko,0.000888889,bj);
     Event("KO DISPATCH","nativeReaction=true alert="+AI.GetAlertLevel(self)+" mode="+mode+" ret="+r+" source="+bj+" thrown="+src+" thrownPhysical="+Physics.HasPhysics(src));
    }catch(e){Event("KO ERROR",""+e);}
   }else Event("KO SKIP","candidate="+(raw<0)+" alert="+AI.GetAlertLevel(self)+" mode="+mode+" nativeSandbag="+sand+" safeBJ="+bj);
   SetOneShotTimer("VIPI032ResolveImpact",0.1);
  }catch(e){if(IsDataSet("VIPI032Pending"))ClearData("VIPI032Pending");print("[VIPI037] IMPACT ERROR "+e+"\n");}
 }
 function OnVIPI032Gravity()
 {
  try{
   if(!IsDataSet("VIPI032Pending")||GetData("VIPI032Pending")!=message().from||message().data!=message().from||message().data2!=1)return;
   local age=Engine.SimTime()-message().data3;
   if(age>=0&&age<=500)SetData("VIPI032GravityPending",1);
  }catch(e){Event("GRAVITY MESSAGE ERROR",""+e);}
 }
 function OnVIPI032Incoming()
 {
  try{
   if(!IsDataSet("VIPI032Pending")||GetData("VIPI032Pending")!=message().from||message().data!=message().from)return;
   local age=Engine.SimTime()-message().data3;
   if(age>=0&&age<=500)SetData("VIPI032Incoming",message().data2);
  }catch(e){Event("INCOMING ERROR",""+e);}
 }
 function SeenPlayer()
 {
  try{
   local p=Object.Named("Player"),id=Link.GetOne("AIAwareness",self,p);
   if(!id){Event("VISUAL CHECK","no awareness link");return false;}
   local flags=LinkTools.LinkGetData(id,"Flags");
   if(typeof flags!="integer"){Event("VISUAL CHECK","unknown flags="+flags);return false;}
   local seen=(flags&1)!=0;
   Event("VISUAL CHECK","flags="+flags+" seen="+seen);return seen;
  }catch(e){Event("VISUAL CHECK ERROR",""+e);return false;}
 }
 function StopSearch()
 {
  try{
   if(IsDataSet("VIPI032SearchMin")){
    local cap="AI_AlertCap";
    if(Property.PossessedSimple(self,cap)&&Property.Get(self,cap,"Min level")==2){
     Property.Set(self,cap,"Min level",GetData("VIPI032SearchMin"));
     Event("SEARCH RELEASE","min="+Property.Get(self,cap,"Min level"));
    }
    ClearData("VIPI032SearchMin");
   }
   if(IsDataSet("VIPI032SearchMarker")){
    local m=GetData("VIPI032SearchMarker");
    if(Object.Exists(m))Object.Destroy(m);
    ClearData("VIPI032SearchMarker");
   }
   foreach(k in ["VIPI032SearchDue","VIPI032SearchOrigin","VIPI032SearchDir","VIPI032SearchStep"]){if(IsDataSet(k))ClearData(k);}
  }catch(e){Event("SEARCH CLEANUP ERROR",""+e);}
 }
 function SearchStep()
 {
  if(!IsDataSet("VIPI032SearchDue"))return;
  try{
   if(!ValidAI()||GetProperty("HitPoints")<=0||Object.HasMetaProperty(self,"M-KnockedOut")||GetProperty("AI_Mode")==4||AI.GetAlertLevel(self)>=3||Engine.SimTime()>=GetData("VIPI032SearchDue")){StopSearch();return;}
   if(SeenPlayer()){StopSearch();if(Property.PossessedSimple(self,"AI_Alertness"))Property.Set(self,"AI_Alertness","Level",3);Event("SEARCH CONTACT","native visual contact");return;}
   local behavior=Property.Get(self,"AI","Behavior set");
   // Do not force civilians to walk toward danger, let their native reactions run.
   if(behavior=="Human with sword"||behavior=="Human with bow"){
    local step=IsDataSet("VIPI032SearchStep")?GetData("VIPI032SearchStep"):0;
    local p=Object.Position(self),dir=GetData("VIPI032SearchDir"),hit=vector(0),dest=null;
    local dirs=[dir,vector(-dir.y,dir.x,0),vector(dir.y,-dir.x,0),dir*(-1.0)];
    for(local i=0;i<4&&dest==null;i++){
     local d=dirs[(step+i)%4];
     foreach(len in [5.0,3.0]){
      local x=p+d*len;
      if(Engine.PortalRaycast(p,x,hit)){dest=x;break;}
     }
    }
    if(dest!=null){
     local m=IsDataSet("VIPI032SearchMarker")?GetData("VIPI032SearchMarker"):0;
     if(!m||!Object.Exists(m)){m=Object.Create("Marker");if(m)SetData("VIPI032SearchMarker",m);}
     if(m){
      Object.Teleport(m,dest,vector(0));
      local r=AI.MakeGotoObjLoc(self,m,1,1);
      Event("SEARCH MOVE","dest="+dest+" ret="+r+" step="+step);
     }
    }else Event("SEARCH NO ROUTE","");
    SetData("VIPI032SearchStep",step+1);
   }
   SetOneShotTimer("VIPI032SearchTick",2.5);
  }catch(e){Event("SEARCH ERROR",""+e);StopSearch();}
 }
 function StartSearch(incoming)
 {
  try{
   local cap="AI_AlertCap";
   if(!IsDataSet("VIPI032SearchMin")){
    if(!Property.Possessed(self,cap)){
     AI.SetMinimumAlert(self,2);
     if(!Property.PossessedSimple(self,cap)){Event("SEARCH SKIP","no local cap created");return;}
     SetData("VIPI032SearchMin",0);
    }else{
     local oldMin=Property.Get(self,cap,"Min level");
     if(!Property.PossessedSimple(self,cap)){
      local donor=Object.Archetype(self);
      if(!Property.Possessed(donor,cap)||Property.Get(donor,cap,"Min level")!=oldMin||Property.Get(donor,cap,"Max level")!=Property.Get(self,cap,"Max level")||Property.Get(donor,cap,"Min relax after peak")!=Property.Get(self,cap,"Min relax after peak")){Event("SEARCH SKIP","cap donor mismatch");return;}
      Property.CopyFrom(self,cap,donor);
     }
     if(!Property.PossessedSimple(self,cap)||oldMin!=0||Property.Get(self,cap,"Max level")<2){Event("SEARCH SKIP","cap not safe");return;}
     SetData("VIPI032SearchMin",oldMin);
     Property.Set(self,cap,"Min level",2);
    }
   }
   local d=vector(-incoming.x,-incoming.y,0);
   if(d.Length()<0.1){local f=Object.ObjectToWorld(self,vector(1,0,0))-Object.Position(self);d=vector(f.x,f.y,0);}
   if(d.Length()<0.1)d=vector(1,0,0);
   SetData("VIPI032SearchDir",d.GetNormalized());
   SetData("VIPI032SearchDue",Engine.SimTime()+10000);
   SetData("VIPI032SearchStep",0);
   Property.Set(self,"AI_Alertness","Level",2);
   Event("SEARCH START","duration=10 incoming="+incoming+" localMin="+Property.Get(self,cap,"Min level"));
   SetOneShotTimer("VIPI032SearchTick",0.85);
  }catch(e){Event("SEARCH START ERROR",""+e);StopSearch();}
 }
 function ChipDamage(src,recent)
 {
  try{
   local h=Object.Named("Human");
   if(!h||!Object.InheritsFrom(self,h)){Event("CHIP SKIP","non-human damage rules preserved");return;}
   if(recent){Event("CHIP SKIP","native damage already happened");return;}
   local prop="HitPoints",hp=GetProperty(prop);
   if(typeof hp!="integer"||hp<=1){Event("CHIP SKIP","nonlethal floor");return;}
   local donor=0;
   if(!Property.PossessedSimple(self,prop)){
    donor=Object.Archetype(self);
    if(!donor||!Property.Possessed(donor,prop)||Property.Get(donor,prop,"")!=hp){Event("CHIP SKIP","no exact HP donor");return;}
    Property.CopyFrom(self,prop,donor);
   }
   if(!Property.PossessedSimple(self,prop)){Event("CHIP SKIP","HP not local");return;}
   Property.SetSimple(self,prop,hp-1);
   Event("CHIP APPLIED","object="+src+" before="+hp+" after="+GetProperty(prop)+" donor="+donor+" shared="+(donor?Property.Get(donor,prop,""):"none"));
  }catch(e){Event("CHIP ERROR",""+e);}
 }
  function StunDiagStop(reason)
 {
  try{
   if(!IsDataSet("VIPI034ProbeActive"))return;
   local now=Engine.SimTime(),at=GetData("VIPI034ProbeAt"),onset=GetData("VIPI034ProbeOnset");
   print("[VIPI037] STUN PROBE END victim="+self+" source="+GetData("VIPI034ProbeSource")+" reason="+reason+" elapsedMs="+(now-at)+" onsetMs="+(onset>=0?onset-at:-1)+" lastStunned="+GetData("VIPI034ProbeLast")+" initialStunned="+GetData("VIPI034ProbeInitial")+"\n");
   foreach(k in ["VIPI034ProbeActive","VIPI034ProbeAt","VIPI034ProbeSource","VIPI034ProbeOnset","VIPI034ProbeLast","VIPI034ProbeInitial"]){if(IsDataSet(k))ClearData(k);}
  }catch(e){print("[VIPI037] STUN PROBE END ERROR "+e+"\n");}
 }
 function StunDiagStart(source)
 {
  try{
   if(!ValidAI()||GetProperty("HitPoints")<=0||Object.HasMetaProperty(self,"M-KnockedOut"))return;
   if(IsDataSet("VIPI034ProbeActive"))StunDiagStop("interrupted_by_new_hit");
   local now=Engine.SimTime(),st=AI.IsStunned(self)?1:0;
   SetData("VIPI034ProbeActive",1);SetData("VIPI034ProbeAt",now);SetData("VIPI034ProbeSource",source);
   SetData("VIPI034ProbeInitial",st);SetData("VIPI034ProbeLast",st);SetData("VIPI034ProbeOnset",st?now:-1);
   Event("STUN PROBE BEGIN","source="+source+" initialStunned="+st+" sampleMs=50");
   if(!IsDataSet("VIPI034ProbeQueued")){SetOneShotTimer("VIPI034StunPoll",0.05);SetData("VIPI034ProbeQueued",1);}
  }catch(e){print("[VIPI037] STUN PROBE BEGIN ERROR "+e+"\n");}
 }
 function StunDiagSnapshot(phase)
 {
  try{
   if(!ValidAI())return;
   local st=AI.IsStunned(self)?1:0;
   Event("STUN SNAPSHOT","phase="+phase+" stunned="+st);
  }catch(e){print("[VIPI037] STUN SNAPSHOT ERROR "+e+"\n");}
 }
 function StunDiagSample(phase)
 {
  try{
   if(!IsDataSet("VIPI034ProbeActive"))return;
   if(!ValidAI()||GetProperty("HitPoints")<=0||Object.HasMetaProperty(self,"M-KnockedOut")){StunDiagStop("KO_or_dead");return;}
   local now=Engine.SimTime(),at=GetData("VIPI034ProbeAt"),age=now-at;
   if(age<0||age>=6000){StunDiagStop("timeout_or_clock_reset");return;}
   local st=AI.IsStunned(self)?1:0,last=GetData("VIPI034ProbeLast"),onset=GetData("VIPI034ProbeOnset");
   if(st!=last){
    SetData("VIPI034ProbeLast",st);
    if(st){SetData("VIPI034ProbeOnset",now);Event("STUN ON","source="+GetData("VIPI034ProbeSource")+" elapsedMs="+age+" phase="+phase);}
    else{
     Event("STUN OFF","source="+GetData("VIPI034ProbeSource")+" elapsedMs="+age+" observedStunMs="+(onset>=0?now-onset:-1)+" initialStunned="+GetData("VIPI034ProbeInitial")+" phase="+phase);
     StunDiagStop("ended");return;
    }
   }
  }catch(e){print("[VIPI037] STUN SAMPLE ERROR "+e+"\n");StunDiagStop("error");}
 }
 function StunDiagPoll()
 {
  try{
   if(IsDataSet("VIPI034ProbeQueued"))ClearData("VIPI034ProbeQueued");
   StunDiagSample("poll");
   if(IsDataSet("VIPI034ProbeActive")){SetOneShotTimer("VIPI034StunPoll",0.05);SetData("VIPI034ProbeQueued",1);}
  }catch(e){print("[VIPI037] STUN POLL ERROR "+e+"\n");}
 }
 function ImpactFeel(src,recent,heavy,shortThrownStun=false)
 {
  local human=Object.Named("Human"),isHuman=human&&Object.InheritsFrom(self,human);
  try{
   if(!AI.IsStunned(self)){
    local tags=heavy?"ReceiveWound 0":"discover, recoil";StunDiagStart("impact:"+(heavy?"heavy":"light")+":"+src);local stunSeconds=(shortThrownStun&&heavy&&isHuman)?2.5:0.0;local r=AI.Stun(self,tags,"",stunSeconds);StunDiagSample("after_impact_stun");
    Event("RECOIL","native "+tags+" requestedSeconds="+stunSeconds+" heavy="+heavy+" human="+isHuman+" ret="+r);
    if(!isHuman&&!r&&!heavy){
     local fallback=AI.Stun(self,"ReceiveWound 0","",0.0);
     Event("CREATURE RECOIL FALLBACK","native ReceiveWound 0 ret="+fallback);
    }
   }else {StunDiagSnapshot("impact_already_stunned");Event("RECOIL SKIP","already stunned");}
  }catch(e){Event("RECOIL ERROR",""+e);}
  if(recent){Event("IMPACT SOUND SKIP","native damage audio preserved");return;}
  try{
   local sample="bj_body1";
      local r=Sound.PlayAtObject(self,sample,self);
   Event("IMPACT SOUND","sample="+sample+" route=direct spatial ret="+r);
   if(!r){
    local schema=Object.Named("bjack_flesh");
    if(schema){local ok=Sound.PlaySchemaAtObject(self,schema,self);Event("IMPACT SOUND FALLBACK","bjack_flesh ret="+ok);}
   }
  }catch(e){Event("IMPACT SOUND ERROR",""+e);}
 }
 function ResolveImpact()
 {
  if(!IsDataSet("VIPI032Pending"))return;
  local src=GetData("VIPI032Pending");ClearData("VIPI032Pending");local gravity=IsDataSet("VIPI032GravityPending");if(gravity)ClearData("VIPI032GravityPending");
  local sand=IsDataSet("VIPI032SandPending");if(sand)ClearData("VIPI032SandPending");
  if(sand)Event("SANDBAG RESOLVE","source="+src+" sourceExists="+Object.Exists(src)+" gravity="+gravity);
  local incoming=IsDataSet("VIPI032Incoming")?GetData("VIPI032Incoming"):vector(0);
  if(IsDataSet("VIPI032Incoming"))ClearData("VIPI032Incoming");
  try{
   if(!ValidAI()||GetProperty("HitPoints")<=0)return;
   if(Object.HasMetaProperty(self,"M-KnockedOut")||GetProperty("AI_Mode")==5){
    StopSearch();Event("KO ACCEPTED","thrown="+src);
    if(Object.HasMetaProperty(self,"M-KnockedOut")&&(Object.Exists(src)||sand)){
     if(Object.Exists(src))PostMessage(src,"VIPI032KONoise");
     // Source type was authenticated synchronously at collision; 2 denotes gravity sandbag.
          local crate=Object.Named("Crate"),hammer=Object.Named("Hammers"),code=0;
     if(gravity)code=sand?2:1;
          else if(sand){
      code=7;
      if(src in VIPI032BagByObject){local rec=VIPI032BagByObject[src],age=Engine.SimTime()-rec.at;if(rec.active&&age>=0&&age<=5000&&(age<250||rec.speed>5.0))code=5;}
     }
     else if(crate&&Object.InheritsFrom(src,crate))code=3;
     else if(hammer&&Object.InheritsFrom(src,hammer))code=4;
     else if(VIPI032HeavyRock(src))code=6;
     if(code&&(!sand||!IsDataSet("VIPI032BagVerifiedAt")||Engine.SimTime()-GetData("VIPI032BagVerifiedAt")>500))PostMessage(self,"VIPImpactKnockoutConfirmed",src,Engine.SimTime(),code);
     if(code==1&&crate&&Object.Exists(src)&&Object.InheritsFrom(src,crate))PostMessage(src,"VIPI037GravityBreak",self,Engine.SimTime());
      Event("KO SOURCE CLASS","code="+code+" object="+src);
     Event("KO CLASSIFIED","gravity="+gravity+" sand="+sand+" thrown="+src);
    }
    return;
   }
   local mode=GetProperty("AI_Mode");if(mode!=3&&mode!=4)return;
   Event("KO NOT CONFIRMED","thrown="+src);
   local hammer=Object.Named("Hammers"),crate=Object.Named("Crate"),isHammer=Object.Exists(src)&&hammer&&Object.InheritsFrom(src,hammer),isCrate=Object.Exists(src)&&crate&&Object.InheritsFrom(src,crate);
   local hp=GetProperty("HitPoints"),recent=IsDataSet("VIPI032NativeDamageAt")&&Engine.SimTime()-GetData("VIPI032NativeDamageAt")<=350;
   local human=Object.Named("Human");
   if(!human||!Object.InheritsFrom(self,human)){
    ImpactFeel(src,recent,isCrate||isHammer||sand||VIPI032HeavyRock(src));
    Event("CREATURE NATIVE RULES","stun and impact audio only; HP, KO, alert and behavior unchanged");
    SetOneShotTimer("VIPI032CheckLater",2.0);
    return;
   }
   if(!isHammer)ChipDamage(src,recent);else Event("CHIP SKIP","hammer native damage only"); ImpactFeel(src,recent,isCrate||isHammer||sand||VIPI032HeavyRock(src),!gravity);
   SetOneShotTimer("VIPI032CheckAlert",0.25);
   SetOneShotTimer("VIPI032CheckLater",2.0);
   // Only the directly hit AI. No minimum alert pulse, damage, awareness or AI mode changes.
   local cap="AI_AlertCap",alert="AI_Alertness",meta=Object.Named("M-AlertCapZero");
   local min=0,max=3,relax=0,localCap=false;
   if(Property.Possessed(self,cap)){
    min=Property.Get(self,cap,"Min level");
    max=Property.Get(self,cap,"Max level");
    relax=Property.Get(self,cap,"Min relax after peak");
    localCap=Property.PossessedSimple(self,cap);
   }
   Event("DIRECT BEFORE","min="+min+" max="+max+" relax="+relax+" local="+localCap);
   if((min!=0&&!(min==2&&max==3&&localCap))||(max!=0&&max!=3)){Event("DIRECT SKIP","preserve special cap");return;}
   if(!Property.PossessedSimple(self,alert)){Event("DIRECT SKIP","alert property is not local");return;}
   if(max==0){
    if(!meta||!Object.HasMetaProperty(self,meta)){Event("DIRECT SKIP","unknown zero cap");return;}
    if(!localCap){
     if(Property.Get(meta,cap,"Min level")!=min||Property.Get(meta,cap,"Max level")!=max||Property.Get(meta,cap,"Min relax after peak")!=relax){
      Event("DIRECT SKIP","donor mismatch");return;
     }
     local c=Property.CopyFrom(self,cap,meta);
     Event("LOCAL COPY","ret="+c+" local="+Property.PossessedSimple(self,cap));
     if(!Property.PossessedSimple(self,cap))return;
    }
    local r=Property.Set(self,cap,"Max level",3);
    Event("CAP OPEN","ret="+r+" localMax="+Property.Get(self,cap,"Max level")+" sharedMax="+Property.Get(meta,cap,"Max level"));
    if(Property.Get(self,cap,"Max level")!=3||Property.Get(meta,cap,"Max level")!=0)return;
   }
   if(mode!=4&&AI.GetAlertLevel(self)<3&&!SeenPlayer()){if(min==2&&max==3&&localCap&&!IsDataSet("VIPI032SearchMin")){Event("SEARCH EXISTING","preserve existing local search ownership");return;}StartSearch(incoming);return;}
   StopSearch();
   local r=Property.Set(self,alert,"Level",3);
   Event("DIRECT ALERT","ret="+r+" current="+Property.Get(self,alert,"Level")+" peak="+Property.Get(self,alert,"Peak"));
   SetOneShotTimer("VIPI032CheckFast",0.05);
   Event("DIRECT AFTER","local alert only; no awareness edits");
  }catch(e){print("[VIPI037] ACTIVE ERROR id="+self+" "+e+"\n");}
 }
 function OnTimer()
 {
  if(message().name=="VIPI034StunPoll"){StunDiagPoll();return;}
   if(message().name=="VIPI032SearchTick"){SearchStep();return;}
  if(message().name=="VIPI032ResolveImpact"){ResolveImpact();return;}if(message().name=="VIPI032NativeBagVerify"){VerifyNativeBag();return;}
  if(message().name=="VIPI032CheckFast"||message().name=="VIPI032CheckAlert"||message().name=="VIPI032CheckLater"){Event("REACTION CHECK",message().name+" min="+Property.Get(self,"AI_AlertCap","Min level")+" max="+Property.Get(self,"AI_AlertCap","Max level")+" level="+Property.Get(self,"AI_Alertness","Level"));return;}
  if(message().name!="VIPI032Observe"||!ValidAI())return;
  try{
   if(GetProperty("HitPoints")<=0)return;
   if(NearPlayer()){
    local p=Object.Named("Player"),w="?",bow="?",aw="?",a=AI.GetAlertLevel(self),m=GetProperty("AI_Mode"),ko=Object.HasMetaProperty(self,"M-KnockedOut");
    try{local k=LinkTools.LinkKindNamed("CurWeapon");if(k){w="none";foreach(id in Link.GetAll(k,p,0)){local l=sLink();l.LinkGet(id);w=l.dest+":"+Object.GetName(Object.Archetype(l.dest));}}}catch(e){}
    try{bow=Bow.IsEquipped();}catch(e){}
    try{local k=LinkTools.LinkKindNamed("AIAwareness");if(k)aw=Link.AnyExist(k,self,p);}catch(e){}
    local state="alert="+a+" mode="+m+" ko="+ko+" awarenessLink="+aw+" weapon="+w+" bow="+bow;
    if(!IsDataSet("VIPI032Observed")||GetData("VIPI032Observed")!=state){local label=IsDataSet("VIPI032Observed")?"OBSERVE":"ROSTER";SetData("VIPI032Observed",state);Event(label,state);}
   }else if(IsDataSet("VIPI032Observed"))ClearData("VIPI032Observed");
   SetOneShotTimer("VIPI032Observe",0.5);
  }catch(e){print("[VIPI037] OBSERVE ERROR id="+self+" "+e+"\n");}
 }
 function OnDamage()
 {
  try{
   if(!ValidAI())return;
   if(message().damage>0)SetData("VIPI032NativeDamageAt",Engine.SimTime());
   local c=message().culprit,a="?",k="?";
   if(c>0&&Object.Exists(c))a=Object.GetName(Object.Archetype(c));
   try{k=Object.GetName(message().kind);}catch(e){}
    try{local bjArch=Object.Named("Blackjack");if(message().damage>0&&c>0&&Object.Exists(c)&&bjArch&&Object.InheritsFrom(c,bjArch))StunDiagStart("native_blackjack:"+c);}catch(e){print("[VIPI037] STUN DAMAGE TRACE ERROR "+e+"\n");}
   print("[VIPI037] NATIVE DAMAGE t="+Engine.SimTime()+" victim="+self+" name="+Object.GetName(self)+" arch="+Object.GetName(Object.Archetype(self))+" culprit="+c+" culpritArch="+a+" kind="+message().kind+" kindName="+k+" amount="+message().damage+" "+VIPI032State(self)+" "+VIPI032PlayerState()+"\n");
  }catch(e){print("[VIPI037] DAMAGE ERROR "+e+"\n");}
 }
}