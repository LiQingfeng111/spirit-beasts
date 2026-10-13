## 技能数据 Resource
## 学习点：用 class_name 后，别处可以直接写 MoveData.new()
class_name MoveData
extends Resource

@export var id: String = ""
@export var display_name: String = ""
## 属性：fire / water / grass / normal
@export var element: String = "normal"
@export var power: int = 40
@export var accuracy: int = 100
@export var max_pp: int = 20
## 0=物理(用攻/防) 1=特殊(用特攻/特防) 2=变化
@export var category: int = 0
@export var description: String = ""
