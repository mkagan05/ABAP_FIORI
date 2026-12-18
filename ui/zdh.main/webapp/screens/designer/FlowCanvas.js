sap.ui.define([
	"sap/ui/core/Control",
	"sap/base/security/encodeXML",
	"./FlowGraph"
], function (Control, encodeXML, FlowGraph) {
	"use strict";

	var C = { line: "#8396A8", sel: "#0064D9", on: "#3BB27B", ret: "#C0392B", retText: "#AA0808", ink: "#1D2D3E", muted: "#556B82",
		label: "#475E75", esign: "#5D36FF" };
	var FILL = { start: "#F5FAE5", end: "#EFF1F2", gateway: "#FFF8D6", esign: "#F1ECFF", sap: "#E6F7F7", review: "#EBF8FF",
		final: "#F5FAE5" };
	var SVGNS = "http://www.w3.org/2000/svg";

	function esc(s) {
		return encodeXML(String(s === undefined || s === null ? "" : s));
	}
	function cut(s, n) {
		s = String(s || "");
		return s.length > n ? s.slice(0, n - 1) + "…" : s;
	}
	function text(x, y, s, sAttr) {
		return "<text x=\"" + x + "\" y=\"" + y + "\" " + sAttr + ">" + esc(s) + "</text>";
	}

	/**
	 * Akış tuvali (SVG): adımlar, kenarlar, seçim, simülasyon vurgusu. Adım sürüklenince "move", sağ kenardaki
	 * tutamaçtan başka adıma sürüklenince "connect"; tıklama / Enter / Boşluk "select", Delete "delete".
	 * Paletten bırakma görünümdeki DropInfo ile; toSvgPoint ekran noktasını tuval koordinatına çevirir.
	 */
	var FlowCanvas = Control.extend("zdh.main.screens.designer.FlowCanvas", {
		metadata: {
			properties: {
				graph: { type: "object" },
				/** Seçili adım kimliği ya da "kaynak>hedef" kenarı. */
				selected: { type: "string", defaultValue: "" },
				highlight: { type: "string[]", defaultValue: [] },
				/** "SLA: {0} sa" biçimi. */
				slaPattern: { type: "string", defaultValue: "SLA: {0}" },
				ariaLabel: { type: "string", defaultValue: "" }
			},
			events: {
				select: { parameters: { id: { type: "string" } } },
				move: { parameters: { id: { type: "string" }, x: { type: "int" }, y: { type: "int" } } },
				connect: { parameters: { src: { type: "string" }, tgt: { type: "string" } } },
				"delete": { parameters: { id: { type: "string" } } }
			}
		},

		renderer: {
			apiVersion: 2,
			render: function (rm, oCanvas) {
				rm.openStart("div", oCanvas).class("zdhCanvas").openEnd().close("div");
			}
		},

		/** Ekran noktası → tuval koordinatı. */
		toSvgPoint: function (iClientX, iClientY) {
			var oSvg = this.getDomRef() && this.getDomRef().querySelector("svg");
			if (!oSvg || !oSvg.getScreenCTM()) {
				return { x: 380, y: 100 };
			}
			var p = oSvg.createSVGPoint();
			p.x = iClientX;
			p.y = iClientY;
			p = p.matrixTransform(oSvg.getScreenCTM().inverse());
			return { x: Math.round(p.x), y: Math.round(p.y) };
		},

		/** Dinleyiciler öğe başına bir kez: apiVersion 2 yeniden çizimde aynı DOM öğesini korur. */
		onAfterRendering: function () {
			var oDom = this.getDomRef();
			oDom.innerHTML = this._svg();
			if (this._oBound !== oDom) {
				this._oBound = oDom;
				oDom.addEventListener("pointerdown", this._onDown.bind(this));
				oDom.addEventListener("click", this._onClick.bind(this));
				oDom.addEventListener("keydown", this._onKey.bind(this));
			}
		},

		_svg: function () {
			var g = this.getGraph() || { steps: [], edges: [] }, that = this;
			var sSel = this.getSelected(), aHl = this.getHighlight() || [];
			var mById = {};
			g.steps.forEach(function (s) { mById[s.id] = s; });
			var iRet = 0;
			var sEdges = g.edges.map(function (e) {
				var a = mById[e.src], b = mById[e.tgt];
				if (!a || !b) {
					return "";
				}
				var sId = e.src + ">" + e.tgt, bSel = sId === sSel;
				var p = FlowGraph.edgePath(a, b, e.ret, e.ret ? 40 + 30 * iRet++ : 0);
				var bOn = aHl.indexOf(e.src) >= 0 && aHl.indexOf(e.tgt) >= 0 && aHl.indexOf(e.tgt) === aHl.indexOf(e.src) + 1;
				var sStroke = bSel ? C.sel : e.ret ? C.ret : bOn ? C.sel : C.line;
				var sMarker = bSel || bOn ? "zdhArA" : e.ret ? "zdhArR" : "zdhAr";
				return "<g class=\"zdhEdge\" data-edge=\"" + esc(sId) + "\">" +
					"<path d=\"" + p.d + "\" fill=\"none\" stroke=\"transparent\" stroke-width=\"12\"/>" +
					"<path d=\"" + p.d + "\" fill=\"none\" stroke=\"" + sStroke + "\" stroke-width=\"" + (bSel || bOn ? 2.6 : 1.6) + "\"" +
					(e.ret ? " stroke-dasharray=\"5 4\"" : "") + " marker-end=\"url(#" + that.getId() + "-" + sMarker + ")\"/>" +
					(e.label ? text(p.lx, p.ly, e.label, "font-size=\"12\" font-weight=\"600\" fill=\"" + (e.ret ? C.retText : C.label) + "\"") : "") +
					"</g>";
			}).join("");
			var sNodes = g.steps.map(function (n) { return that._node(n, n.id === sSel, aHl.indexOf(n.id) >= 0); }).join("");
			var iW = Math.max(780, Math.max.apply(null, g.steps.map(function (n) { return n.x; }).concat([0])) + 130);
			var iH = Math.max(240, Math.max.apply(null, g.steps.map(function (n) { return n.y; }).concat([0])) + 60);
			var fnMarker = function (sId, sColor) {
				return "<marker id=\"" + that.getId() + "-" + sId + "\" viewBox=\"0 0 10 10\" refX=\"9\" refY=\"5\" markerWidth=\"7\" " +
					"markerHeight=\"7\" orient=\"auto\"><path d=\"M0 0L10 5L0 10z\" fill=\"" + sColor + "\"/></marker>";
			};
			return "<svg xmlns=\"" + SVGNS + "\" viewBox=\"0 0 " + iW + " " + iH + "\" width=\"" + iW + "\" height=\"" + iH + "\" role=\"group\" aria-label=\"" +
				esc(this.getAriaLabel()) + "\"><defs>" + fnMarker("zdhAr", C.line) + fnMarker("zdhArA", C.sel) + fnMarker("zdhArR", C.ret) +
				"</defs>" + sEdges + sNodes + "<line class=\"zdhRubber\" x1=\"0\" y1=\"0\" x2=\"0\" y2=\"0\" stroke=\"" + C.sel +
				"\" stroke-width=\"2\" stroke-dasharray=\"4 3\" visibility=\"hidden\"/></svg>";
		},

		_node: function (n, bSel, bOn) {
			var sStroke = bSel ? C.sel : bOn ? C.on : C.line, iSw = bSel || bOn ? 3 : 1.4, s;
			var sLabel = "font-size=\"13\" font-weight=\"600\" fill=\"" + C.ink + "\"", sSub = "font-size=\"11\" fill=\"" + C.muted + "\"";
			var oBox = FlowGraph.nodeBox(n), iHw = oBox.w / 2;
			if (n.kind === "start" || n.kind === "end") {
				s = "<circle cx=\"" + n.x + "\" cy=\"" + n.y + "\" r=\"22\" fill=\"" + FILL[n.kind] + "\" stroke=\"" + sStroke +
					"\" stroke-width=\"" + (n.kind === "end" ? iSw + 2 : iSw) + "\"/>" +
					text(n.x + 32, n.y - 2, n.name, sLabel) + text(n.x + 32, n.y + 14, n.sub, sSub);
			} else if (n.kind === "gateway") {
				s = "<polygon points=\"" + n.x + "," + (n.y - 34) + " " + (n.x + 34) + "," + n.y + " " + n.x + "," + (n.y + 34) + " " +
					(n.x - 34) + "," + n.y + "\" fill=\"" + FILL.gateway + "\" stroke=\"" + sStroke + "\" stroke-width=\"" + iSw + "\"/>" +
					text(n.x, n.y + 5, "?", "font-size=\"16\" text-anchor=\"middle\" fill=\"#A93E00\"") +
					text(n.x + 44, n.y - 2, n.name, sLabel) + text(n.x + 44, n.y + 14, n.sub, sSub);
			} else {
				var bEsign = n.kind === "esign";
				s = "<rect x=\"" + (n.x - 100) + "\" y=\"" + (n.y - 28) + "\" width=\"200\" height=\"56\" rx=\"10\" fill=\"" +
					(FILL[n.kind] || "#FFFFFF") + "\" stroke=\"" + (bEsign && !bSel && !bOn ? C.esign : sStroke) + "\" stroke-width=\"" + iSw +
					"\"" + (bEsign ? " stroke-dasharray=\"6 4\"" : "") + "/>" +
					(n.kind === "parallel" ? "<rect x=\"" + (n.x - 96) + "\" y=\"" + (n.y - 24) +
						"\" width=\"192\" height=\"48\" rx=\"8\" fill=\"none\" stroke=\"#B8C4D0\" stroke-width=\"1\"/>" : "") +
					text(n.x, n.y - 3, cut(n.name, 28), sLabel + " text-anchor=\"middle\"") +
					text(n.x, n.y + 14, cut(n.sub, 34), sSub + " text-anchor=\"middle\"") +
					(n.sla ? text(n.x + 94, n.y - 34, this.getSlaPattern().replace("{0}", n.sla),
						"font-size=\"10\" text-anchor=\"end\" fill=\"" + C.muted + "\"") : "");
			}
			var sHandle = n.kind === "end" ? "" : "<circle class=\"zdhHandle\" data-handle=\"" + esc(n.id) + "\" cx=\"" + (n.x + iHw) +
				"\" cy=\"" + n.y + "\" r=\"6\" fill=\"#FFFFFF\" stroke=\"" + C.sel + "\" stroke-width=\"1.6\"/>";
			return "<g class=\"zdhNode" + (bSel ? " zdhNodeSel" : "") + "\" data-node=\"" + esc(n.id) + "\" tabindex=\"0\" role=\"button\"" +
				" aria-pressed=\"" + bSel + "\" aria-label=\"" + esc(n.name || n.kind) + "\">" + s + sHandle + "</g>";
		},

		_closest: function (oTarget, sAttr) {
			var o = oTarget && oTarget.closest ? oTarget.closest("[" + sAttr + "]") : null;
			return o ? o.getAttribute(sAttr) : "";
		},

		_onDown: function (oEvent) {
			if (oEvent.button !== 0) {
				return;
			}
			var sHandle = this._closest(oEvent.target, "data-handle");
			var sNode = sHandle ? "" : this._closest(oEvent.target, "data-node");
			if (!sHandle && !sNode) {
				return;
			}
			var that = this, oStart = this.toSvgPoint(oEvent.clientX, oEvent.clientY);
			var oStep = FlowGraph.step(this.getGraph(), sHandle || sNode);
			var oG = this.getDomRef().querySelector("[data-node=\"" + CSS.escape(sNode || sHandle) + "\"]");
			var oLine = this.getDomRef().querySelector(".zdhRubber");
			var bMoved = false;
			this._bDragged = false;
			function move(e) {
				var p = that.toSvgPoint(e.clientX, e.clientY);
				if (!bMoved && Math.abs(p.x - oStart.x) + Math.abs(p.y - oStart.y) < 4) {
					return;
				}
				bMoved = true;
				if (sHandle) {
					oLine.setAttribute("x1", oStep.x + FlowGraph.nodeBox(oStep).w / 2);
					oLine.setAttribute("y1", oStep.y);
					oLine.setAttribute("x2", p.x);
					oLine.setAttribute("y2", p.y);
					oLine.setAttribute("visibility", "visible");
				} else {
					oG.setAttribute("transform", "translate(" + (p.x - oStart.x) + " " + (p.y - oStart.y) + ")");
				}
			}
			function up(e) {
				document.removeEventListener("pointermove", move);
				document.removeEventListener("pointerup", up);
				if (!bMoved) {
					return;
				}
				that._bDragged = true;
				var p = that.toSvgPoint(e.clientX, e.clientY);
				if (sHandle) {
					oLine.setAttribute("visibility", "hidden");
					var sTgt = that._closest(document.elementFromPoint(e.clientX, e.clientY), "data-node");
					if (sTgt && sTgt !== sHandle) {
						that.fireConnect({ src: sHandle, tgt: sTgt });
					}
				} else {
					that.fireMove({ id: sNode, x: Math.max(20, oStep.x + p.x - oStart.x), y: Math.max(40, oStep.y + p.y - oStart.y) });
				}
			}
			document.addEventListener("pointermove", move);
			document.addEventListener("pointerup", up);
		},

		_onClick: function (oEvent) {
			if (this._bDragged) {
				this._bDragged = false;
				return;
			}
			var sId = this._closest(oEvent.target, "data-node") || this._closest(oEvent.target, "data-edge");
			if (sId) {
				this.fireSelect({ id: sId });
			}
		},

		_onKey: function (oEvent) {
			var sId = this._closest(oEvent.target, "data-node");
			if (!sId) {
				return;
			}
			if (oEvent.key === "Enter" || oEvent.key === " ") {
				oEvent.preventDefault();
				this.fireSelect({ id: sId });
			} else if (oEvent.key === "Delete") {
				oEvent.preventDefault();
				this.fireDelete({ id: sId });
			}
		},

		/** Yeniden çizimden sonra seçili adıma odak (klavye kullanıcısı yerini kaybetmez). */
		focusSelected: function () {
			var o = this.getDomRef() && this.getDomRef().querySelector(".zdhNodeSel");
			if (o) {
				o.focus();
			}
		}
	});
	return FlowCanvas;
});
