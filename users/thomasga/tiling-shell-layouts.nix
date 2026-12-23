rec {
  cols = id: widths: {
    inherit id;
    tiles = let
      n = builtins.length widths;
      go = i: x: ws:
        if ws == []
        then []
        else
          [
            {
              inherit x;
              y = 0;
              width = builtins.head ws;
              height = 1;
              groups =
                (
                  if i < n - 1
                  then [(i + 1)]
                  else []
                )
                ++ (
                  if i > 0
                  then [i]
                  else []
                );
            }
          ]
          ++ go (i + 1) (x + builtins.head ws) (builtins.tail ws);
    in
      go 0 0 widths;
  };

  rows = id: heights: {
    inherit id;
    tiles = [
      {
        x = 0;
        y = 0;
        width = 1;
        height = builtins.elemAt heights 0;
        groups = [1];
      }
      {
        x = 0;
        y = builtins.elemAt heights 0;
        width = 1;
        height = builtins.elemAt heights 1;
        groups = [1];
      }
    ];
  };

  # 25-50-25 stays first: it is the extension's fallback for a new monitor.
  samsung = [
    (cols "Samsung 25-50-25" [0.25 0.5 0.25])
    (cols "Samsung 33-66" [0.33 0.67])
    (cols "Samsung 66-33" [0.67 0.33])
    (cols "50-50 columns" [0.5 0.5])
  ];
}
