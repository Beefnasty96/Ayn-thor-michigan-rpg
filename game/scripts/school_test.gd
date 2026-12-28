class_name SchoolTest
extends HospitalTest
## The tests of HospitalTest for the schools (see Schools): `--headless -- --radius=0 --far=0 --school=scan [--only=okemos] [--part=0/4]
## [--furnish=1 --pieces=1] [--draw=DIR]`, `--school=views --only=okemos --shot=out.png [--rooms=sc_gym,sc_library] [--each=1]`,
## `--school=outside --only=okemos --shot=out.png [--look=main,gym,sign,field,play,whole]`, `--fixed-fps 60 -- --school=walk --only=okemos`.
## --every=50 takes only every fiftieth of them.


func _kind() -> String:
	return Schools.KIND


func _word() -> String:
	return "school"


func _must() -> Dictionary:
	return SchoolFurnish.SCHOOL_MUST


func _ways() -> Array:
	return ["main", "gym"]
