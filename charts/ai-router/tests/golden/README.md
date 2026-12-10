# golden/ — C02 captured LiteLLM config golden

`config.yaml` is the rendered ConfigMap DATA of the canonical plan-Commands
render (`--set domain=spencerslab.com --set clusterName=gpu
--set bitwardenIds.litellm=test-uuid`), captured ONCE at the C02 completion
commit via the recipe in `../test_config_golden.py` (CAPTURE constant).
Parity is parsed-YAML equality, never bytes (TEST_SPEC §1 law). Re-capture
happens only through the test session — a silent rehash defeats the pin.
