extends SceneTree
var Model = preload("res://game/run_model.gd")
var failures := []
func verify(ok: bool, label: String) -> void:
    if not ok: failures.append(label)
func _initialize():
    var m=Model.new()
    m.start(0,42)
    m.foes.resize(2)
    for i in range(2):
        var target: Dictionary=m.foes[i]
        target.x=235.0+float(i)*60
        target.home=target.x
        target.y=m.FLOOR
        target.hover=0.0
        target.speed=0.0
        target.range=10.0
    var a: float=m.foes[0].hp
    var b: float=m.foes[1].hp
    var mana: float=m.mana
    m.attack()
    var attack_damage: float=a-m.foes[0].hp
    verify(attack_damage >= 59 and attack_damage <= 65,"normal hit in reference range")
    a=m.foes[0].hp
    m.ability(1)
    verify(is_equal_approx(mana-m.mana,65.0),"mana cost")
    for i in range(25): m.advance(1.0/60,0.0,false)
    verify(is_equal_approx(m.foes[0].hp,a),"mark retains readable telegraph")
    m.advance(1.0/60,0.0,false)
    verify(is_equal_approx(a-m.foes[0].hp,float(m.MARK_DAMAGE)) and m.MARK_DAMAGE > 2.0*attack_damage,"mark hits first target for greater than two base attacks")
    verify(is_equal_approx(b-m.foes[1].hp,float(m.MARK_DAMAGE)),"mark also hits second target")
    a=m.foes[0].hp
    for i in range(10): m.advance(1.0/60,0.0,false)
    verify(is_equal_approx(m.foes[0].hp,a),"no duplicate damage during linger")
    m.prepare_run(0,42)
    m.shop.add_gold(100)
    verify(m.buy("health_potion") and m.buy("health_potion"),"buy same consumable twice")
    verify(m.begin_prepared_stage(),"leave shop to consume items in battle")
    m.hp=m.max_hp
    verify(m.use_item(0)==Vector2i.ZERO and m.shop.stack_count(0)==2,"at full HP, potion not consumed")
    m.hp=m.max_hp-47.5
    var heal = m.use_item(0)
    verify(heal.x>0 and is_equal_approx(m.hp,m.max_hp) and m.shop.stack_count(0)==1,"heal capped and exactly one consumed")
    m.hp=m.max_hp-230
    verify(m.use_item(0).x==int(m.Shop.CATALOG[6].hp) and m.shop.consumables.is_empty(),"last potion releases inventory slot")
    print("BadGame mark and consumables: ",failures)
    quit(0 if failures.is_empty() else 1)
