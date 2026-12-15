sap.ui.define([
	"sap/ui/core/Control",
	"./markupGeom",
	"./i18n"
], function (Control, markupGeom, i18n) {
	"use strict";

	var SVG_NS = "http://www.w3.org/2000/svg";
	var TOOLS = ["select", "highlight", "note", "draw", "stamp"];
	var COLORS = ["#FFD400", "#E9730C", "#D20A0A", "#5D36FF", "#00A3A3"];
	var STAMPS = ["APPROVED", "REJECTED", "SEEN", "DRAFT"];
	var MIN_SIZE = 0.005;
	var DRAW_TOL = 0.002;

	function el(sTag, sClass, sText) {
		var o = document.createElement(sTag);
		if (sClass) {
			o.className = sClass;
		}
		if (sText) {
			o.textContent = sText;
		}
		return o;
	}
	function svg(sTag, mAttr) {
		var o = document.createElementNS(SVG_NS, sTag);
		Object.keys(mAttr).forEach(function (k) {
			o.setAttribute(k, mAttr[k]);
		});
		return o;
	}
	function pct(f) {
		return (f * 100) + "%";
	}
	function r4(f) {
		return Math.round(Math.min(1, Math.max(0, f)) * 10000) / 10000;
	}
	function sToolOf(oLayer) {
		return oLayer.getEditable() ? oLayer.getTool() : "none";
	}
	function text(sKey) {
		return i18n.getText(sKey);
	}

	/**
	 * Sayfa üstüne oturan işaret katmanı: vurgu (H), not (N), serbest çizim (D), damga (S).
	 * Konumlar sayfa boyutuna oranla (0–1) tutulur; katman, konumlu bir kabın tamamını kaplar.
	 * Kalıcılık çağıranındır: yeni işaret `create`, silme isteği `remove` ile bildirilir.
	 * @class
	 * @extends sap.ui.core.Control
	 * @alias zdh.lib.MarkupLayer
	 * @public
	 */
	var MarkupLayer = Control.extend("zdh.lib.MarkupLayer", {
		metadata: {
			library: "zdh.lib",
			properties: {
				/** İşaretler: { MarkId, Page, Kind, Geom (JSON), Color, Text, Stamp, CreatedAt, CreatedByName } */
				marks: { type: "object", defaultValue: [] },
				/** select | highlight | note | draw | stamp | none */
				tool: { type: "string", defaultValue: "select" },
				color: { type: "string", defaultValue: "#FFD400" },
				/** APPROVED | REJECTED | SEEN | DRAFT */
				stamp: { type: "string", defaultValue: "SEEN" },
				page: { type: "int", defaultValue: 1 },
				editable: { type: "boolean", defaultValue: true }
			},
			events: {
				create: { parameters: { mark: { type: "object" } } },
				remove: { parameters: { markId: { type: "string" } } },
				select: { parameters: { markId: { type: "string" } } }
			}
		},

		renderer: {
			apiVersion: 2,
			render: function (oRm, oControl) {
				oRm.openStart("div", oControl);
				oRm.class("zdhMarkupLayer");
				// Yerleşim satır içi: kap konumlu olmalı, katman onu tümüyle kaplar.
				oRm.style("position", "absolute");
				oRm.style("inset", "0");
				oRm.openEnd();
				oRm.close("div");
			}
		}
	});

	// Özellik değişimi katmanı yeniden çizdirmez (DocPreview'da DOM'u taşınır); yalnız iç DOM yenilenir.
	["marks", "tool", "color", "stamp", "page", "editable"].forEach(function (sProp) {
		var sSetter = "set" + sProp.charAt(0).toUpperCase() + sProp.slice(1);
		MarkupLayer.prototype[sSetter] = function (vValue) {
			this.setProperty(sProp, vValue, true);
			this._draw();
			return this;
		};
	});

	MarkupLayer.prototype.onAfterRendering = function () {
		var oDom = this.getDomRef();
		oDom.addEventListener("click", this._onClick.bind(this));
		oDom.addEventListener("keydown", this._onKey.bind(this));
		this._draw();
	};

	MarkupLayer.prototype._draw = function () {
		var oDom = this.getDomRef();
		if (!oDom) {
			return;
		}
		oDom.textContent = "";
		this._oDrag = null;
		var bEdit = this.getEditable();
		if (bEdit) {
			oDom.appendChild(this._bar());
		}
		var oSurf = el("div", "zdhMarkupSurface");
		var sTool = sToolOf(this);
		oSurf.style.cssText = "position:absolute;inset:0;touch-action:" + (sTool === "none" || sTool === "select" ? "auto" : "none");
		oSurf.classList.add("zdhMarkupTool-" + sTool);
		var oSvg = svg("svg", { "class": "zdhMarkupSvg", viewBox: "0 0 1 1", preserveAspectRatio: "none",
			style: "position:absolute;inset:0;width:100%;height:100%;overflow:visible" });
		oSurf.appendChild(oSvg);
		var iPage = this.getPage();
		var that = this;
		(this.getMarks() || []).forEach(function (oMark) {
			if (Number(oMark.PageNo || 1) === iPage) {
				that._drawMark(oMark, oSurf, oSvg);
			}
		});
		["pointerdown", "pointermove", "pointerup"].forEach(function (sType) {
			oSurf.addEventListener(sType, that._onPointer.bind(that));
		});
		oDom.appendChild(oSurf);
		this._oSurf = oSurf;
		this._oSvg = oSvg;
	};

	MarkupLayer.prototype._bar = function () {
		var that = this;
		var oBar = el("div", "zdhMarkupBar");
		oBar.setAttribute("role", "toolbar");
		TOOLS.forEach(function (sTool) {
			var oBtn = el("button", "zdhMarkupBtn", text("mkTool_" + sTool));
			oBtn.type = "button";
			oBtn.setAttribute("aria-pressed", String(that.getTool() === sTool));
			oBtn.onclick = function () {
				that.setTool(sTool);
			};
			oBar.appendChild(oBtn);
		});
		var oColors = el("span", "zdhMarkupColors");
		oColors.setAttribute("role", "group");
		oColors.setAttribute("aria-label", text("mkColor"));
		COLORS.forEach(function (sColor) {
			var oBtn = el("button", "zdhMarkupSwatch");
			oBtn.type = "button";
			oBtn.style.background = sColor;
			oBtn.title = sColor;
			oBtn.setAttribute("aria-label", text("mkColor") + " " + sColor);
			oBtn.setAttribute("aria-pressed", String(that.getColor().toUpperCase() === sColor));
			oBtn.onclick = function () {
				that.setColor(sColor);
			};
			oColors.appendChild(oBtn);
		});
		oBar.appendChild(oColors);
		if (this.getTool() === "stamp") {
			var oSel = el("select", "zdhMarkupStampSel");
			oSel.setAttribute("aria-label", text("mkStamp"));
			STAMPS.forEach(function (sCode) {
				var oOpt = el("option", "", text("mkStamp_" + sCode));
				oOpt.value = sCode;
				oOpt.selected = sCode === that.getStamp();
				oSel.appendChild(oOpt);
			});
			oSel.onchange = function () {
				that.setStamp(oSel.value);
			};
			oBar.appendChild(oSel);
		}
		return oBar;
	};

	MarkupLayer.prototype._markEl = function (oNode, oMark) {
		oNode.setAttribute("data-mark", oMark.MarkId);
		oNode.setAttribute("tabindex", "0");
		oNode.setAttribute("role", "button");
		var sDesc = oMark.Kind === "N" ? oMark.Text : oMark.Kind === "S" ? text("mkStamp_" + (oMark.Stamp || "SEEN")) : "";
		oNode.setAttribute("aria-label", i18n.getText("mkMark", [text("mkKind_" + oMark.Kind)]) + (sDesc ? ": " + sDesc : ""));
		if (oMark.MarkId === this._sSelected) {
			oNode.classList.add("zdhMarkSelected");
		}
		return oNode;
	};

	MarkupLayer.prototype._drawMark = function (oMark, oSurf, oSvg) {
		var g = markupGeom.geom(oMark);
		if (!g) {
			return;
		}
		var sColor = oMark.Color || "#FFD400";
		var oNode;
		if (oMark.Kind === "H") {
			oNode = svg("rect", { x: g.x, y: g.y, width: g.w, height: g.h, fill: sColor, "fill-opacity": "0.35", "class": "zdhMarkH" });
			oSvg.appendChild(this._markEl(oNode, oMark));
		} else if (oMark.Kind === "D") {
			oNode = svg("polyline", {
				points: (g.pts || []).map(function (p) { return p[0] + "," + p[1]; }).join(" "),
				fill: "none", stroke: sColor, "stroke-width": "2", "vector-effect": "non-scaling-stroke",
				"stroke-linecap": "round", "stroke-linejoin": "round", "class": "zdhMarkD"
			});
			oSvg.appendChild(this._markEl(oNode, oMark));
		} else if (oMark.Kind === "N" || oMark.Kind === "S") {
			oNode = el("div", oMark.Kind === "N" ? "zdhMarkNote" : "zdhMarkStamp");
			oNode.style.left = pct(g.x);
			oNode.style.top = pct(g.y);
			if (oMark.Kind === "N") {
				var oPin = el("span", "zdhMarkNotePin");
				oPin.style.background = sColor;
				oNode.appendChild(oPin);
				oNode.appendChild(el("span", "zdhMarkNoteText", oMark.Text || ""));
				oNode.title = oMark.Text || "";
			} else {
				oNode.textContent = markupGeom.stampLabel(oMark, text);
				oNode.style.color = sColor;
				oNode.style.borderColor = sColor;
			}
			oSurf.appendChild(this._markEl(oNode, oMark));
		}
	};

	MarkupLayer.prototype._onClick = function (oEvt) {
		var oMarkEl = oEvt.target.closest && oEvt.target.closest("[data-mark]");
		if (!oMarkEl) {
			return;
		}
		this._sSelected = oMarkEl.getAttribute("data-mark");
		this.getDomRef().querySelectorAll(".zdhMarkSelected").forEach(function (o) {
			o.classList.remove("zdhMarkSelected");
		});
		oMarkEl.classList.add("zdhMarkSelected");
		this.fireSelect({ markId: this._sSelected });
	};

	MarkupLayer.prototype._onKey = function (oEvt) {
		var oMarkEl = oEvt.target.closest && oEvt.target.closest("[data-mark]");
		if (!oMarkEl) {
			return;
		}
		if (oEvt.key === "Enter" || oEvt.key === " ") {
			oEvt.preventDefault();
			this._onClick(oEvt);
		} else if ((oEvt.key === "Delete" || oEvt.key === "Backspace") && this.getEditable()) {
			oEvt.preventDefault();
			this.fireRemove({ markId: oMarkEl.getAttribute("data-mark") });
		}
	};

	MarkupLayer.prototype._ratio = function (oEvt) {
		var r = this._oSurf.getBoundingClientRect();
		if (!r.width || !r.height) {
			return null;
		}
		return { x: r4((oEvt.clientX - r.left) / r.width), y: r4((oEvt.clientY - r.top) / r.height) };
	};

	MarkupLayer.prototype._base = function (sKind, oGeom) {
		return { PageNo: this.getPage(), Kind: sKind, Color: this.getColor(), Geom: JSON.stringify(oGeom) };
	};

	MarkupLayer.prototype._onPointer = function (oEvt) {
		var sTool = sToolOf(this);
		if (sTool === "select" || sTool === "none" || (oEvt.button && oEvt.button !== 0)) {
			return;
		}
		if (oEvt.target.closest && oEvt.target.closest(".zdhMarkupNoteInput")) {
			return;
		}
		var p = this._ratio(oEvt);
		if (!p) {
			return;
		}
		if (oEvt.type === "pointerdown") {
			oEvt.preventDefault();
			try {
				this._oSurf.setPointerCapture(oEvt.pointerId);
			} catch (e) {
				// yapay olaylarda yakalama olmayabilir
			}
			this._oDrag = { start: p, pts: [[p.x, p.y]], preview: null };
			return;
		}
		var oDrag = this._oDrag;
		if (!oDrag) {
			return;
		}
		if (oEvt.type === "pointermove") {
			this._preview(sTool, oDrag, p);
			return;
		}
		this._oDrag = null;
		if (oDrag.preview) {
			oDrag.preview.remove();
		}
		if (sTool === "highlight") {
			var oRect = markupGeom.rect(oDrag.start, p);
			if (oRect.w >= MIN_SIZE && oRect.h >= MIN_SIZE) {
				this.fireCreate({ mark: this._base("H", oRect) });
			}
		} else if (sTool === "draw") {
			oDrag.pts.push([p.x, p.y]);
			if (oDrag.pts.length >= 2) {
				this.fireCreate({ mark: this._base("D", { pts: markupGeom.simplify(oDrag.pts, DRAW_TOL) }) });
			}
		} else if (sTool === "stamp") {
			var oStamp = this._base("S", { x: p.x, y: p.y });
			oStamp.Stamp = this.getStamp();
			this.fireCreate({ mark: oStamp });
		} else if (sTool === "note") {
			this._noteInput(p);
		}
	};

	MarkupLayer.prototype._preview = function (sTool, oDrag, p) {
		if (sTool === "draw") {
			oDrag.pts.push([p.x, p.y]);
		}
		if (sTool !== "draw" && sTool !== "highlight") {
			return;
		}
		if (oDrag.preview) {
			oDrag.preview.remove();
		}
		if (sTool === "highlight") {
			var r = markupGeom.rect(oDrag.start, p);
			oDrag.preview = svg("rect", { x: r.x, y: r.y, width: r.w, height: r.h, fill: this.getColor(), "fill-opacity": "0.35" });
		} else {
			oDrag.preview = svg("polyline", {
				points: oDrag.pts.map(function (a) { return a[0] + "," + a[1]; }).join(" "),
				fill: "none", stroke: this.getColor(), "stroke-width": "2", "vector-effect": "non-scaling-stroke"
			});
		}
		this._oSvg.appendChild(oDrag.preview);
	};

	MarkupLayer.prototype._noteInput = function (p) {
		var that = this;
		var oOld = this._oSurf.querySelector(".zdhMarkupNoteInput");
		if (oOld) {
			oOld.remove();
		}
		var oInput = el("textarea", "zdhMarkupNoteInput");
		oInput.rows = 3;
		oInput.style.left = pct(p.x);
		oInput.style.top = pct(p.y);
		oInput.setAttribute("aria-label", text("mkNoteInput"));
		oInput.placeholder = text("mkNoteInput");
		oInput.addEventListener("keydown", function (oEvt) {
			oEvt.stopPropagation();
			if (oEvt.key === "Escape") {
				oInput.remove();
			} else if (oEvt.key === "Enter" && !oEvt.shiftKey) {
				oEvt.preventDefault();
				var sText = oInput.value.trim();
				oInput.remove();
				if (sText) {
					var oNote = that._base("N", { x: p.x, y: p.y });
					oNote.Text = sText;
					that.fireCreate({ mark: oNote });
				}
			}
		});
		this._oSurf.appendChild(oInput);
		oInput.focus();
	};

	return MarkupLayer;
});
