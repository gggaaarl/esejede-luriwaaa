/*
 * To change this license header, choose License Headers in Project Properties.
 * To change this template file, choose Tools | Templates
 * and open the template in the editor.
 */
package pe.gob.onpe.mpvdoc.service;

import com.octo.captcha.engine.CaptchaEngine;
import com.octo.captcha.service.captchastore.CaptchaStore;
import com.octo.captcha.service.captchastore.FastHashMapCaptchaStore;
import com.octo.captcha.service.image.DefaultManageableImageCaptchaService;
import com.octo.captcha.service.image.ImageCaptchaService;
import pe.gob.onpe.mpvdoc.web.util.CaptchaPersonalizado;

/**
 * @Author : NLapa
 * @Fecha : 10/07/2017
 * @Objeto : Se crea la clase para el Singletón, creación y obtención.
 */
public class CaptchaSingletonService {
    private static ImageCaptchaService instance = (ImageCaptchaService) new DefaultManageableImageCaptchaService(
            (CaptchaStore) new FastHashMapCaptchaStore(), (CaptchaEngine) new CaptchaPersonalizado(), 180, 100000,
            75000);

    public static ImageCaptchaService getInstance() {
        return instance;
    }
}
