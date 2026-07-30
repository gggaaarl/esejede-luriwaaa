package pe.gob.onpe.tramitedoc.bean;

public class HojaRutaBean {
    private String nuItem;
    private String oficinaDestinatario;
    private String destinatario;
    private String asunto;
    private String prioridad;
    private String motivo;
    private String fechaEmision;
    private String oficinaRemitente;
    private String remitente;
    private String indicacion;
    private String tipoDocumento;
    private String numeroDocumento;

    public String getTipoDocumento() {
        return tipoDocumento;
    }

    public void setTipoDocumento(String tipoDocumento) {
        this.tipoDocumento = tipoDocumento;
    }

    public String getNumeroDocumento() {
        return numeroDocumento;
    }

    public void setNumeroDocumento(String numeroDocumento) {
        this.numeroDocumento = numeroDocumento;
    }

    public String getNuItem() {
        return nuItem;
    }

    public void setNuItem(String nuItem) {
        this.nuItem = nuItem;
    }

    public String getOficinaDestinatario() {
        return oficinaDestinatario;
    }

    public void setOficinaDestinatario(String oficinaDestinatario) {
        this.oficinaDestinatario = oficinaDestinatario;
    }

    public String getDestinatario() {
        return destinatario;
    }

    public void setDestinatario(String destinatario) {
        this.destinatario = destinatario;
    }

    public String getPrioridad() {
        return prioridad;
    }

    public void setPrioridad(String prioridad) {
        this.prioridad = prioridad;
    }

    public String getMotivo() {
        return motivo;
    }

    public void setMotivo(String motivo) {
        this.motivo = motivo;
    }

    public String getFechaEmision() {
        return fechaEmision;
    }

    public void setFechaEmision(String fechaEmision) {
        this.fechaEmision = fechaEmision;
    }

    public String getOficinaRemitente() {
        return oficinaRemitente;
    }

    public void setOficinaRemitente(String oficinaRemitente) {
        this.oficinaRemitente = oficinaRemitente;
    }

    public String getRemitente() {
        return remitente;
    }

    public void setRemitente(String remitente) {
        this.remitente = remitente;
    }

    public String getIndicacion() {
        return indicacion;
    }

    public void setIndicacion(String indicacion) {
        this.indicacion = indicacion;
    }

    public String getAsunto() {
        return asunto;
    }

    public void setAsunto(String asunto) {
        this.asunto = asunto;
    }
}
