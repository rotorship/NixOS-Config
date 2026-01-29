$env.PATH = (
  $env.PATH
  | split row (char esep)
  | append ($env.HOME | path join .cargo | path join bin)
)
