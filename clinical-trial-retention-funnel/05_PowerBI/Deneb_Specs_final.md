# Deneb (Vega-Lite) specifications used in the dashboard

Final versions of the five Deneb visuals. In Power BI: add a Deneb visual, put the listed fields in Values, open Edit > Vega-Lite, paste the spec, Apply. The `.pbix` file is the source of truth; these files are provided so the visuals can be rebuilt or reviewed without opening Power BI.

Colour rule used everywhere: teal = participants who stay, coral = participants who leave, everything else neutral.

## 1. Overview: 100-dot participant chart
Fields: `Dot[Dot Number]`, measure `Dot Group` (see PowerBI_DAX_Reference for the `Dot` table and measure).
```json
{
 "$schema": "https://vega.github.io/schema/vega-lite/v5.json",
 "data": {
  "name": "dataset"
 },
 "autosize": {
  "type": "fit",
  "contains": "padding"
 },
 "padding": {
  "left": 6,
  "right": 8,
  "top": 4,
  "bottom": 4
 },
 "transform": [
  {
   "calculate": "(datum['Dot Number'] - 1) % 10",
   "as": "col"
  },
  {
   "calculate": "floor((datum['Dot Number'] - 1) / 10)",
   "as": "row"
  }
 ],
 "layer": [
  {
   "mark": {
    "type": "circle",
    "size": 260,
    "opacity": 1,
    "tooltip": true
   },
   "encoding": {
    "x": {
     "field": "col",
     "type": "quantitative",
     "scale": {
      "domain": [
       -0.6,
       17.6
      ]
     },
     "axis": null
    },
    "y": {
     "field": "row",
     "type": "quantitative",
     "scale": {
      "domain": [
       -0.6,
       9.6
      ],
      "reverse": true
     },
     "axis": null
    },
    "color": {
     "field": "Dot Group",
     "type": "nominal",
     "legend": null,
     "scale": {
      "domain": [
       "Completed",
       "Participant-driven",
       "Safety & efficacy",
       "Clinician & protocol",
       "Study-level",
       "Unclassified"
      ],
      "range": [
       "#8FCBC5",
       "#E76F51",
       "#E76F51",
       "#E76F51",
       "#E76F51",
       "#E76F51"
      ]
     }
    }
   }
  },
  {
   "transform": [
    {
     "filter": "datum['Dot Group'] == 'Completed'"
    },
    {
     "aggregate": [
      {
       "op": "count",
       "as": "n"
      }
     ]
    }
   ],
   "mark": {
    "type": "text",
    "align": "left",
    "baseline": "middle",
    "fontSize": 25,
    "fontWeight": "bold",
    "color": "#1E7F86"
   },
   "encoding": {
    "x": {
     "datum": 11.2,
     "type": "quantitative"
    },
    "y": {
     "datum": 0.8,
     "type": "quantitative"
    },
    "text": {
     "field": "n",
     "type": "quantitative"
    }
   }
  },
  {
   "transform": [
    {
     "filter": "datum['Dot Group'] == 'Completed'"
    },
    {
     "aggregate": [
      {
       "op": "count",
       "as": "n"
      }
     ]
    }
   ],
   "mark": {
    "type": "text",
    "align": "left",
    "baseline": "middle",
    "fontSize": 13,
    "fontWeight": "normal",
    "color": "#1F2933",
    "dx": 46,
    "dy": 2
   },
   "encoding": {
    "x": {
     "datum": 11.2,
     "type": "quantitative"
    },
    "y": {
     "datum": 0.8,
     "type": "quantitative"
    },
    "text": {
     "value": "finish"
    }
   }
  },
  {
   "transform": [
    {
     "filter": "datum['Dot Group'] != 'Completed'"
    },
    {
     "aggregate": [
      {
       "op": "count",
       "as": "n"
      }
     ]
    }
   ],
   "mark": {
    "type": "text",
    "align": "left",
    "baseline": "middle",
    "fontSize": 25,
    "fontWeight": "bold",
    "color": "#C4472B"
   },
   "encoding": {
    "x": {
     "datum": 11.2,
     "type": "quantitative"
    },
    "y": {
     "datum": 2.4,
     "type": "quantitative"
    },
    "text": {
     "field": "n",
     "type": "quantitative"
    }
   }
  },
  {
   "transform": [
    {
     "filter": "datum['Dot Group'] != 'Completed'"
    },
    {
     "aggregate": [
      {
       "op": "count",
       "as": "n"
      }
     ]
    }
   ],
   "mark": {
    "type": "text",
    "align": "left",
    "baseline": "middle",
    "fontSize": 13,
    "fontWeight": "normal",
    "color": "#1F2933",
    "dx": 46,
    "dy": 2
   },
   "encoding": {
    "x": {
     "datum": 11.2,
     "type": "quantitative"
    },
    "y": {
     "datum": 2.4,
     "type": "quantitative"
    },
    "text": {
     "value": "leave"
    }
   }
  },
  {
   "data": {
    "values": [
     {
      "y_pos": 4.6,
      "color": "#8FCBC5"
     },
     {
      "y_pos": 5.9,
      "color": "#E76F51"
     }
    ]
   },
   "mark": {
    "type": "circle",
    "size": 90,
    "opacity": 1
   },
   "encoding": {
    "x": {
     "datum": 11.4,
     "type": "quantitative"
    },
    "y": {
     "field": "y_pos",
     "type": "quantitative"
    },
    "color": {
     "field": "color",
     "type": "nominal",
     "scale": null
    }
   }
  },
  {
   "data": {
    "values": [
     {
      "y_pos": 4.6,
      "t": "Finished the trial"
     },
     {
      "y_pos": 5.9,
      "t": "Left the trial"
     }
    ]
   },
   "mark": {
    "type": "text",
    "align": "left",
    "baseline": "middle",
    "dx": 12,
    "fontSize": 13,
    "color": "#1F2933"
   },
   "encoding": {
    "x": {
     "datum": 11.4,
     "type": "quantitative"
    },
    "y": {
     "field": "y_pos",
     "type": "quantitative"
    },
    "text": {
     "field": "t",
     "type": "nominal"
    }
   }
  }
 ],
 "config": {
  "font": "Segoe UI",
  "view": {
   "stroke": null
  },
  "axis": {
   "labelFont": "Segoe UI"
  },
  "text": {
   "font": "Segoe UI"
  }
 }
}
```

## 2. Overview: heat map (phase x trial length)
Fields from `Trial`: `nct_id`, `phase_label`, `duration_band`, `started`, `completed`, `admin_dropped`.
```json
{
 "$schema": "https://vega.github.io/schema/vega-lite/v5.json",
 "data": {
  "name": "dataset"
 },
 "autosize": {
  "type": "fit",
  "contains": "padding"
 },
 "padding": {
  "left": 4,
  "right": 6,
  "top": 2,
  "bottom": 2
 },
 "transform": [
  {
   "filter": "indexof(['Phase 2','Phase 3','Phase 4','Not applicable'], datum.phase_label) >= 0 && indexof(['6-11 months','12-23 months','24+ months'], datum.duration_band) >= 0"
  },
  {
   "aggregate": [
    {
     "op": "count",
     "as": "n"
    },
    {
     "op": "sum",
     "field": "started",
     "as": "s"
    },
    {
     "op": "sum",
     "field": "completed",
     "as": "c"
    },
    {
     "op": "sum",
     "field": "admin_dropped",
     "as": "a"
    }
   ],
   "groupby": [
    "phase_label",
    "duration_band"
   ]
  },
  {
   "calculate": "datum.c / (datum.s - datum.a)",
   "as": "ret"
  },
  {
   "calculate": "format(datum.ret, '.1%') + '  (' + datum.n + ')'",
   "as": "txt"
  },
  {
   "calculate": "datum.phase_label == 'Phase 2' && datum.duration_band == '24+ months' ? '#E76F51' : '#FFFFFF'",
   "as": "edge"
  },
  {
   "calculate": "datum.phase_label == 'Phase 2' && datum.duration_band == '24+ months' ? 4 : 2",
   "as": "edgew"
  }
 ],
 "encoding": {
  "x": {
   "field": "duration_band",
   "type": "ordinal",
   "sort": [
    "6-11 months",
    "12-23 months",
    "24+ months"
   ],
   "axis": {
    "title": null,
    "orient": "top",
    "labelAngle": 0,
    "labelFontSize": 13,
    "ticks": false,
    "domain": false
   }
  },
  "y": {
   "field": "phase_label",
   "type": "ordinal",
   "sort": [
    "Phase 2",
    "Phase 3",
    "Phase 4",
    "Not applicable"
   ],
   "axis": {
    "title": null,
    "labelFontSize": 13,
    "ticks": false,
    "domain": false
   }
  }
 },
 "layer": [
  {
   "mark": {
    "type": "rect"
   },
   "encoding": {
    "color": {
     "field": "ret",
     "type": "quantitative",
     "scale": {
      "type": "threshold",
      "domain": [
       0.85,
       0.88,
       0.9,
       0.91
      ],
      "range": [
       "#E3F1F0",
       "#BFE0DC",
       "#8FCBC5",
       "#4FA9A3",
       "#1E7F86"
      ]
     },
     "legend": null
    },
    "stroke": {
     "field": "edge",
     "type": "nominal",
     "scale": null
    },
    "strokeWidth": {
     "field": "edgew",
     "type": "quantitative",
     "scale": null
    },
    "tooltip": [
     {
      "field": "phase_label",
      "title": "Phase"
     },
     {
      "field": "duration_band",
      "title": "Trial length"
     },
     {
      "field": "n",
      "title": "Trials"
     },
     {
      "field": "ret",
      "title": "Retention",
      "format": ".1%"
     }
    ]
   }
  },
  {
   "mark": {
    "type": "text",
    "fontSize": 14,
    "fontWeight": "bold"
   },
   "encoding": {
    "text": {
     "field": "txt",
     "type": "nominal"
    },
    "color": {
     "condition": {
      "test": "datum.ret >= 0.91",
      "value": "#FFFFFF"
     },
     "value": "#1F2933"
    }
   }
  }
 ],
 "config": {
  "font": "Segoe UI",
  "view": {
   "stroke": null
  },
  "axis": {
   "labelFont": "Segoe UI"
  },
  "text": {
   "font": "Segoe UI"
  }
 }
}
```

## 3. Drivers: range plot
Fields from `Trial`: `nct_id`, `duration_band`, `phase_label`, `sponsor_group`, `enrollment_band`, `retention_excl_admin`.
```json
{
 "$schema": "https://vega.github.io/schema/vega-lite/v5.json",
 "data": {
  "name": "dataset"
 },
 "autosize": {
  "type": "fit",
  "contains": "padding"
 },
 "padding": {
  "left": 4,
  "right": 16,
  "top": 4,
  "bottom": 2
 },
 "transform": [
  {
   "fold": [
    "duration_band",
    "phase_label",
    "sponsor_group",
    "enrollment_band"
   ],
   "as": [
    "factor",
    "level"
   ]
  },
  {
   "filter": "(datum.factor != 'duration_band' || indexof(['3-5 months','6-11 months','12-23 months','24+ months'], datum.level) >= 0) && (datum.factor != 'phase_label' || indexof(['Phase 1','Phase 2','Phase 3','Phase 4','Not applicable'], datum.level) >= 0)"
  },
  {
   "aggregate": [
    {
     "op": "q1",
     "field": "retention_excl_admin",
     "as": "q1"
    },
    {
     "op": "median",
     "field": "retention_excl_admin",
     "as": "med"
    },
    {
     "op": "q3",
     "field": "retention_excl_admin",
     "as": "q3"
    },
    {
     "op": "count",
     "as": "n"
    }
   ],
   "groupby": [
    "factor",
    "level"
   ]
  },
  {
   "calculate": "indexof([\"3-5 months\", \"6-11 months\", \"12-23 months\", \"24+ months\", \"Phase 1\", \"Phase 2\", \"Phase 3\", \"Phase 4\", \"Not applicable\", \"Academic & other\", \"Industry\", \"Government & network\", \"<100\", \"100-299\", \"300-999\", \"1000+\"], datum.level)",
   "as": "ord"
  },
  {
   "filter": "datum.ord >= 0"
  },
  {
   "calculate": "datum.level + '  (' + datum.n + ')'",
   "as": "lbl"
  }
 ],
 "encoding": {
  "y": {
   "field": "lbl",
   "type": "nominal",
   "sort": {
    "field": "ord",
    "op": "min"
   },
   "scale": {
    "paddingInner": 0.45
   },
   "axis": {
    "title": null,
    "ticks": false,
    "domain": false,
    "labelFontSize": 11,
    "labelLimit": 220
   }
  }
 },
 "layer": [
  {
   "mark": {
    "type": "bar",
    "height": 11,
    "opacity": 1
   },
   "encoding": {
    "x": {
     "field": "q1",
     "type": "quantitative",
     "scale": {
      "domain": [
       0.7,
       1.0
      ]
     },
     "axis": {
      "title": null,
      "format": "%",
      "values": [
       0.7,
       0.8,
       0.9,
       1.0
      ],
      "grid": true,
      "gridColor": "#E4E7EB",
      "domain": false,
      "ticks": false,
      "labelFontSize": 11
     }
    },
    "x2": {
     "field": "q3"
    },
    "color": {
     "field": "factor",
     "type": "nominal",
     "scale": {
      "domain": [
       "duration_band",
       "phase_label",
       "sponsor_group",
       "enrollment_band"
      ],
      "range": [
       "#0E5C63",
       "#4FA9A3",
       "#8FCBC5",
       "#C9D6DA"
      ]
     },
     "legend": {
      "orient": "top",
      "title": null,
      "labelFontSize": 11,
      "symbolSize": 120,
      "labelExpr": "datum.value == 'duration_band' ? 'Trial length' : datum.value == 'phase_label' ? 'Phase' : datum.value == 'sponsor_group' ? 'Sponsor' : 'Trial size'"
     }
    },
    "tooltip": [
     {
      "field": "level",
      "title": "Group"
     },
     {
      "field": "n",
      "title": "Trials"
     },
     {
      "field": "q1",
      "title": "25th percentile",
      "format": ".1%"
     },
     {
      "field": "med",
      "title": "Median",
      "format": ".1%"
     },
     {
      "field": "q3",
      "title": "75th percentile",
      "format": ".1%"
     }
    ]
   }
  },
  {
   "mark": {
    "type": "tick",
    "thickness": 3,
    "height": 17,
    "color": "#E76F51"
   },
   "encoding": {
    "x": {
     "field": "med",
     "type": "quantitative",
     "scale": {
      "domain": [
       0.7,
       1.0
      ]
     }
    }
   }
  },
  {
   "mark": {
    "type": "text",
    "align": "left",
    "dx": 8,
    "fontSize": 12,
    "fontWeight": "bold",
    "color": "#C4472B"
   },
   "encoding": {
    "x": {
     "field": "q3",
     "type": "quantitative",
     "scale": {
      "domain": [
       0.7,
       1.0
      ]
     }
    },
    "text": {
     "field": "med",
     "type": "quantitative",
     "format": ".1%"
    }
   }
  }
 ],
 "config": {
  "font": "Segoe UI",
  "view": {
   "stroke": null
  },
  "axis": {
   "labelFont": "Segoe UI",
   "titleFont": "Segoe UI"
  },
  "text": {
   "font": "Segoe UI"
  },
  "legend": {
   "labelFont": "Segoe UI"
  }
 }
}
```

## 4. Drivers: trial length scatter with trend line
Fields from `Trial`: `nct_id`, `actual_duration`, `retention_excl_admin`, `started`.
```json
{
 "$schema": "https://vega.github.io/schema/vega-lite/v5.json",
 "data": {
  "name": "dataset"
 },
 "autosize": {
  "type": "fit",
  "contains": "padding"
 },
 "padding": {
  "left": 4,
  "right": 10,
  "top": 6,
  "bottom": 4
 },
 "transform": [
  {
   "filter": "datum.actual_duration >= 0"
  }
 ],
 "layer": [
  {
   "data": {
    "values": [
     {
      "x": 12
     },
     {
      "x": 24
     }
    ]
   },
   "mark": {
    "type": "rule",
    "strokeDash": [
     3,
     3
    ],
    "color": "#9AA5B1"
   },
   "encoding": {
    "x": {
     "field": "x",
     "type": "quantitative",
     "scale": {
      "domain": [
       0,
       120
      ],
      "nice": false
     }
    }
   }
  },
  {
   "mark": {
    "type": "circle",
    "color": "#0E5C63",
    "opacity": 0.2,
    "clip": true
   },
   "encoding": {
    "x": {
     "field": "actual_duration",
     "type": "quantitative",
     "scale": {
      "domain": [
       0,
       120
      ],
      "nice": false
     },
     "axis": {
      "title": null,
      "labelFontSize": 12,
      "grid": false,
      "values": [
       0,
       12,
       24,
       36,
       48,
       60,
       72,
       84,
       96,
       108,
       120
      ]
     }
    },
    "y": {
     "field": "retention_excl_admin",
     "type": "quantitative",
     "scale": {
      "domain": [
       0.5,
       1
      ],
      "nice": false
     },
     "axis": {
      "title": null,
      "format": "%",
      "values": [
       0.5,
       0.6,
       0.7,
       0.8,
       0.9,
       1
      ],
      "gridColor": "#E4E7EB",
      "labelFontSize": 12,
      "domain": false,
      "ticks": false
     }
    },
    "size": {
     "field": "started",
     "type": "quantitative",
     "scale": {
      "type": "sqrt",
      "range": [
       8,
       240
      ]
     },
     "legend": null
    },
    "tooltip": [
     {
      "field": "nct_id",
      "title": "Trial"
     },
     {
      "field": "actual_duration",
      "title": "Months"
     },
     {
      "field": "retention_excl_admin",
      "title": "Retention",
      "format": ".1%"
     },
     {
      "field": "started",
      "title": "Participants",
      "format": ","
     }
    ]
   }
  },
  {
   "transform": [
    {
     "filter": "datum.actual_duration <= 120"
    },
    {
     "loess": "retention_excl_admin",
     "on": "actual_duration",
     "bandwidth": 0.5
    }
   ],
   "mark": {
    "type": "line",
    "color": "#E76F51",
    "strokeWidth": 3
   },
   "encoding": {
    "x": {
     "field": "actual_duration",
     "type": "quantitative",
     "scale": {
      "domain": [
       0,
       120
      ],
      "nice": false
     }
    },
    "y": {
     "field": "retention_excl_admin",
     "type": "quantitative",
     "scale": {
      "domain": [
       0.5,
       1
      ],
      "nice": false
     }
    }
   }
  },
  {
   "transform": [
    {
     "filter": "datum.actual_duration > 120"
    },
    {
     "aggregate": [
      {
       "op": "count",
       "as": "n"
      }
     ]
    },
    {
     "calculate": "datum.n + ' trials longer than 120 months are not shown'",
     "as": "msg"
    }
   ],
   "mark": {
    "type": "text",
    "align": "right",
    "fontSize": 10,
    "color": "#52606D"
   },
   "encoding": {
    "x": {
     "datum": 120,
     "type": "quantitative"
    },
    "y": {
     "datum": 0.52,
     "type": "quantitative"
    },
    "text": {
     "field": "msg",
     "type": "nominal"
    }
   }
  }
 ],
 "config": {
  "font": "Segoe UI",
  "view": {
   "stroke": null
  },
  "axis": {
   "labelFont": "Segoe UI",
   "titleFont": "Segoe UI"
  },
  "text": {
   "font": "Segoe UI"
  }
 }
}
```

## 5. Robustness: sensitivity lollipop
Fields from `Scenario`: `scenario`, `retention_pct`, `sort_order`. `retention_pct` reaches Deneb as text, hence `toNumber`.
```json
{
 "$schema": "https://vega.github.io/schema/vega-lite/v5.json",
 "data": {
  "name": "dataset"
 },
 "autosize": {
  "type": "fit",
  "contains": "padding"
 },
 "padding": {
  "left": 4,
  "right": 44,
  "top": 4,
  "bottom": 2
 },
 "transform": [
  {
   "calculate": "toNumber(datum.retention_pct)",
   "as": "v"
  },
  {
   "calculate": "format(toNumber(datum.retention_pct), '.1f') + '%'",
   "as": "lbl"
  },
  {
   "calculate": "replace(replace(replace(datum.scenario, 'Administrative stops counted as drop-outs', 'Administrative stops as drop-outs'), 'Without trials that also list type 1 diabetes', 'Without type 1 diabetes trials'), 'No exclusions at all (all 1,493 trials, crude)', 'No exclusions (1,493 trials, crude)')",
   "as": "name"
  },
  {
   "calculate": "toNumber(datum.sort_order) == 1 ? '#0E5C63' : (toNumber(datum.sort_order) == 9 ? '#E76F51' : '#3E8E92')",
   "as": "clr"
  },
  {
   "calculate": "84",
   "as": "base"
  },
  {
   "calculate": "87",
   "as": "b0"
  },
  {
   "calculate": "91",
   "as": "b1"
  }
 ],
 "layer": [
  {
   "mark": {
    "type": "rect",
    "color": "#E3EFEF"
   },
   "encoding": {
    "x": {
     "field": "b0",
     "type": "quantitative",
     "scale": {
      "domain": [
       84,
       92
      ],
      "nice": false
     }
    },
    "x2": {
     "field": "b1"
    }
   }
  },
  {
   "mark": {
    "type": "rule",
    "strokeWidth": 2
   },
   "encoding": {
    "y": {
     "field": "name",
     "type": "nominal",
     "sort": {
      "field": "sort_order",
      "op": "min"
     },
     "scale": {
      "paddingInner": 0.5
     },
     "axis": {
      "title": null,
      "ticks": false,
      "domain": false,
      "labelFontSize": 12,
      "labelLimit": 300
     }
    },
    "x": {
     "field": "base",
     "type": "quantitative",
     "scale": {
      "domain": [
       84,
       92
      ],
      "nice": false
     },
     "axis": {
      "title": null,
      "values": [
       84,
       86,
       88,
       90,
       92
      ],
      "labelExpr": "datum.value + '%'",
      "grid": false,
      "labelFontSize": 11,
      "domain": false,
      "ticks": false
     }
    },
    "x2": {
     "field": "v"
    },
    "color": {
     "field": "clr",
     "type": "nominal",
     "scale": null,
     "legend": null
    }
   }
  },
  {
   "mark": {
    "type": "circle",
    "size": 170,
    "opacity": 1
   },
   "encoding": {
    "y": {
     "field": "name",
     "type": "nominal",
     "sort": {
      "field": "sort_order",
      "op": "min"
     },
     "scale": {
      "paddingInner": 0.5
     },
     "axis": {
      "title": null,
      "ticks": false,
      "domain": false,
      "labelFontSize": 12,
      "labelLimit": 300
     }
    },
    "x": {
     "field": "v",
     "type": "quantitative",
     "scale": {
      "domain": [
       84,
       92
      ],
      "nice": false
     }
    },
    "color": {
     "field": "clr",
     "type": "nominal",
     "scale": null,
     "legend": null
    },
    "tooltip": [
     {
      "field": "scenario",
      "title": "Scenario"
     },
     {
      "field": "lbl",
      "title": "Retention"
     }
    ]
   }
  },
  {
   "mark": {
    "type": "text",
    "align": "left",
    "dx": 12,
    "fontSize": 12,
    "fontWeight": "bold"
   },
   "encoding": {
    "y": {
     "field": "name",
     "type": "nominal",
     "sort": {
      "field": "sort_order",
      "op": "min"
     },
     "scale": {
      "paddingInner": 0.5
     },
     "axis": {
      "title": null,
      "ticks": false,
      "domain": false,
      "labelFontSize": 12,
      "labelLimit": 300
     }
    },
    "x": {
     "field": "v",
     "type": "quantitative",
     "scale": {
      "domain": [
       84,
       92
      ],
      "nice": false
     }
    },
    "text": {
     "field": "lbl",
     "type": "nominal"
    },
    "color": {
     "field": "clr",
     "type": "nominal",
     "scale": null,
     "legend": null
    }
   }
  }
 ],
 "config": {
  "font": "Segoe UI",
  "view": {
   "stroke": null
  },
  "axis": {
   "labelFont": "Segoe UI"
  },
  "text": {
   "font": "Segoe UI"
  }
 }
}
```

