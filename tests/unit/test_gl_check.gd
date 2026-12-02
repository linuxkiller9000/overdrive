extends "res://addons/gut/test.gd"

const GLCheckScript = preload("res://autoload/GLCheck.gd")

func test_parse_valid_gl_versions() -> void:
	assert_eq(GLCheckScript.parse_gl_version("2.1"), Vector2(2.0, 1.0))
	assert_eq(GLCheckScript.parse_gl_version("3.3 Core Profile"), Vector2(3.0, 3.0))
	assert_eq(GLCheckScript.parse_gl_version("1.4 Mesa"), Vector2(1.0, 4.0))

func test_gl_version_support_threshold() -> void:
	assert_true(GLCheckScript.is_gl_version_supported("2.1"))
	assert_true(GLCheckScript.is_gl_version_supported("3.0"))
	assert_true(GLCheckScript.is_gl_version_supported("4.6 Mesa"))
	assert_false(GLCheckScript.is_gl_version_supported("2.0"))
	assert_false(GLCheckScript.is_gl_version_supported("1.5"))
	assert_false(GLCheckScript.is_gl_version_supported("invalid"))
