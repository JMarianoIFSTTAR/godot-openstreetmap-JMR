class_name TestHostTls
extends GdUnitTestSuite

## Integration checks for configuration supplied by the host project.


func test_tls_certificate_bundle_is_configured() -> void:
	var bundle_path := str(ProjectSettings.get_setting("network/tls/certificate_bundle_override", ""))
	assert_str(bundle_path).is_equal("res://ca-certificates.crt")
	assert_bool(FileAccess.file_exists(bundle_path)).is_true()
	var bundle := FileAccess.open(bundle_path, FileAccess.READ)
	assert_bool(bundle != null).is_true()
	if bundle != null:
		assert_int(bundle.get_length()).is_greater(0)
		bundle.close()
