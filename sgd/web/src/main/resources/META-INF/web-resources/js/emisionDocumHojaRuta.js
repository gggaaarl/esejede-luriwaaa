function fn_HojaDeRuta() {
    var p = Gob.Pcm.SGD.Presentacion;
    var ctrl = (p.RecepDocumAdm && p.RecepDocumAdm.Index.Vista) || (p.EmiDocumAdm && p.EmiDocumAdm.Index.Vista);
    var lisSelect = ctrl.Control.GrdResultado.GetSelectedData();
    if (lisSelect.length === 0) {
        alert_Info("Hoja de Ruta :", "Seleccione una fila de la lista");
        return false;
    }
    if (lisSelect.length > 1) {
        alert_Info("Selección no válida :", "Solo se puede generar hoja de ruta de un documento a la vez");
        return false;
    }
    var nuAnn = lisSelect[0].nuAnn;
    var nuEmi = lisSelect[0].nuEmi;
    var nuExpediente = lisSelect[0].nuExpediente;
    if (!nuExpediente) {
        alert_Info("Hoja de Ruta :", "El documento seleccionado no tiene un número de expediente");
        return false;
    }
    var params = "nuAnn=" + encodeURIComponent(nuAnn) + "&nuEmi=" + encodeURIComponent(nuEmi) + "&nuExpediente=" + encodeURIComponent(nuExpediente);
    ajaxCall("/srDocumentoAdmEmision.do?accion=goExportarHojaRuta&pformatRepor=PDF",
        params, function (data) {
            if (data) {
                if (data.coRespuesta === "0") {
                    var param = { urlDoc: data.noUrl, rutaDoc: data.noDoc, remplazaArchivo: true };
                    fn_genDocDesktop(param, function (data) { });
                } else {
                    bootbox.alert(data.deRespuesta);
                }
            }
        }, 'json', false, true, "POST");
}
