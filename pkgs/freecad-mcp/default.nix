{
  fetchFromGitHub,
  python3Packages,
}:
python3Packages.buildPythonApplication (finalAttrs: {
  pname = "freecad-mcp";
  version = "0.1.33";
  pyproject = true;

  src = fetchFromGitHub {
    owner = "neka-nat";
    repo = "freecad-mcp";
    tag = "v${finalAttrs.version}";
    hash = "sha256-WdQmclRIo+WxQqwe8oonG09Q6fFpVkm7Xy8WBgGGXCc=";
  };

  build-system = [python3Packages.hatchling];

  dependencies = with python3Packages; [
    anyio
    mcp
    pydantic
    pyjwt
    validators
  ];

  # The addon talks to this server over the same protocol; install both from one source.
  passthru.addon = "${finalAttrs.src}/addon/FreeCADMCP";
})
