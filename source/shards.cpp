// Small CPU-only PhysX world for debris. One scene for this single-player demo.
#include <gdextension_interface.gen.h>
#include <PxPhysicsAPI.h>
#include <vector>
using namespace physx;

struct Dispatcher : PxCpuDispatcher {
    void submitTask(PxBaseTask &task) override { task.run(); task.release(); }
    uint32_t getWorkerCount() const override { return 1; }
};
static PxFilterFlags filter(PxFilterObjectAttributes,PxFilterData,PxFilterObjectAttributes,
                            PxFilterData,PxPairFlags &flags,const void*,PxU32) {
    flags = PxPairFlag::eCONTACT_DEFAULT;
    return PxFilterFlag::eDEFAULT;
}
struct World {
    PxDefaultAllocator alloc;
    struct Errors : PxErrorCallback { void reportError(PxErrorCode::Enum,const char* msg,const char*,int) override { fprintf(stderr,"PhysX: %s\n",msg); } } errors;
    Dispatcher jobs;
    PxFoundation* foundation = nullptr;
    PxPhysics* sdk = nullptr;
    PxScene* scene = nullptr;
    PxMaterial* wood = nullptr;
    std::vector<PxRigidDynamic*> bodies;
    void clear(){
        for(auto *b:bodies) b->release();
        bodies.clear();
        if(scene) scene->release();
        scene=nullptr;
    }
    void close(){
        clear();
        if(wood) wood->release();
        if(sdk) sdk->release();
        if(foundation) foundation->release();
        wood=nullptr; sdk=nullptr; foundation=nullptr;
    }
    bool reset(){
        clear();
        if(!foundation) foundation=PxCreateFoundation(PX_PHYSICS_VERSION,alloc,errors);
        if(!foundation) return false;
        if(!sdk) sdk=PxCreatePhysics(PX_PHYSICS_VERSION,*foundation,PxTolerancesScale());
        if(!sdk) return false;
        if(!wood) wood=sdk->createMaterial(.62f,.48f,.26f);
        PxSceneDesc d(sdk->getTolerancesScale());
        d.gravity=PxVec3(0,-14,0);
        d.cpuDispatcher=&jobs; d.filterShader=filter;
        scene=sdk->createScene(d);
        return scene && wood;
    }
    void box(PxVec3 pos,PxVec3 half,PxVec3 v,bool dynamic){
        PxShape* s=sdk->createShape(PxBoxGeometry(half),*wood,true);
        PxRigidActor* actor;
        if(dynamic){
            auto* b=sdk->createRigidDynamic(PxTransform(pos));
            b->setLinearVelocity(v);
            b->setAngularVelocity(PxVec3(v.y*1.8f,v.z*2,-v.x*2));
            b->setMassSpaceInertiaTensor((PxVec3(half.magnitudeSquared())-half.multiply(half))/3.f);
            bodies.push_back(b);
            actor=b;
        } else actor=sdk->createRigidStatic(PxTransform(pos));
        actor->attachShape(*s); s->release(); scene->addActor(*actor);
    }
};
static World world;
static GDExtensionInterfaceGetProcAddress api;
static GDExtensionClassLibraryPtr lib;
static GDExtensionTypeFromVariantConstructorFunc unpack;
static GDExtensionVariantFromTypeConstructorFunc pack;
static GDExtensionInterfaceVariantGetType type_of;
static void* class_name;
#define FN(type,name) reinterpret_cast<GDExtensionInterface##type>(api(name))
enum Op { Reset,Floor,Spawn,Step,Position,Rotation,Clear };
static void invoke(void* userdata,void*,const GDExtensionConstVariantPtr *args,GDExtensionInt count,void* out,GDExtensionCallError* err){
    const auto op=Op(int(intptr_t(userdata)));
    const int sizes[]={0,2,3,0,1,1,0};
    PxVec3 v[3]={PxVec3(0),PxVec3(0),PxVec3(0)},ret(0);
    *err={};
    if(count!=sizes[op]){
        err->error=count<sizes[op]?GDEXTENSION_CALL_ERROR_TOO_FEW_ARGUMENTS:GDEXTENSION_CALL_ERROR_TOO_MANY_ARGUMENTS;
        err->expected=sizes[op]; return;
    }
    for(int i=0;i<count;i++){
        if(type_of(args[i])!=GDEXTENSION_VARIANT_TYPE_VECTOR3){
            err->error=GDEXTENSION_CALL_ERROR_INVALID_ARGUMENT; err->argument=i;
            err->expected=GDEXTENSION_VARIANT_TYPE_VECTOR3; return;
        }
        unpack(&v[i],const_cast<void*>(args[i]));
        if(!v[i].isFinite()){pack(out,&ret);return;}
    }
    if(op==Reset) ret.x=world.reset()?1.f:0.f;
    else if(op==Clear) world.clear();
    else if(world.scene){
        if(op==Step){ world.scene->simulate(1.f/60.f); world.scene->fetchResults(true); }
        if((op==Spawn||op==Floor) && v[1].minElement()>0 && world.bodies.size()<256){
            ret.x=float(world.bodies.size()); world.box(v[0],v[1],v[2],op==Spawn);
        }
        if((op==Position||op==Rotation) && v[0].x>=0 && v[0].x<world.bodies.size()){
            auto pose=world.bodies[size_t(v[0].x)]->getGlobalPose();
            const auto q=pose.q;
            ret=op==Position?pose.p:PxVec3(q.x,q.y,q.z)*(q.w<0?-1.f:1.f);
        }
    }
    pack(out,&ret);
}
static void init(void*,GDExtensionInitializationLevel level){
    if(level!=GDEXTENSION_INITIALIZATION_SCENE) return;
    const auto name=FN(StringNameNewWithLatin1Chars,"string_name_new_with_latin1_chars");
    void *base,*empty,*str=nullptr;
    name(&class_name,"FoundryPhysics",true); name(&base,"Object",true); name(&empty,"",true);
    GDExtensionClassCreationInfo4 c={}; c.is_abstract=true;c.is_exposed=true;
    FN(ClassdbRegisterExtensionClass4,"classdb_register_extension_class4")(lib,&class_name,&base,&c);
    unpack=FN(GetVariantToTypeConstructor,"get_variant_to_type_constructor")(GDEXTENSION_VARIANT_TYPE_VECTOR3);
    pack=FN(GetVariantFromTypeConstructor,"get_variant_from_type_constructor")(GDEXTENSION_VARIANT_TYPE_VECTOR3);
    type_of=FN(VariantGetType,"variant_get_type");
    const char* methods[]={"reset_world","add_floor","spawn","step","position","rotation","clear_world"};
    GDExtensionPropertyInfo ret={GDEXTENSION_VARIANT_TYPE_VECTOR3,&empty,&empty,0,&str,6};
    for(int i=0;i<7;i++){
        void* method;name(&method,methods[i],true);
        GDExtensionClassMethodInfo m={};m.name=&method;m.method_userdata=(void*)intptr_t(i);m.call_func=invoke;
        m.method_flags=GDEXTENSION_METHOD_FLAG_STATIC|GDEXTENSION_METHOD_FLAG_VARARG|GDEXTENSION_METHOD_FLAG_NORMAL;
        m.has_return_value=true;m.return_value_info=&ret;
        FN(ClassdbRegisterExtensionClassMethod,"classdb_register_extension_class_method")(lib,&class_name,&m);
    }
}
static void shutdown(void*,GDExtensionInitializationLevel level){
    if(level!=GDEXTENSION_INITIALIZATION_SCENE) return;
    world.close();
    FN(ClassdbUnregisterExtensionClass,"classdb_unregister_extension_class")(lib,&class_name);
}
extern "C" __declspec(dllexport) GDExtensionBool foundry_init(
    GDExtensionInterfaceGetProcAddress a,GDExtensionClassLibraryPtr l,GDExtensionInitialization* i){
    api=a;lib=l;i->minimum_initialization_level=GDEXTENSION_INITIALIZATION_SCENE;
    i->initialize=init;i->deinitialize=shutdown;return true;
}
