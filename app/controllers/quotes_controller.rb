class QuotesController < ApplicationController
  SUCCESS_MESSAGE = "Votre demande de devis a été envoyée avec succès ! Vous recevrez votre devis dans les 24 heures."

  def new
    @quote = Quote.new
  end

  def create
    @quote = Quote.new(quote_params)

    if params[:website].present?
      Rails.logger.info("[QuotesController#create] Champ piège rempli, demande ignorée")
      return redirect_with_success
    end

    unless Turnstile.verify(params["cf-turnstile-response"], remote_ip: request.remote_ip)
      flash.now[:error] = "La vérification anti-robots n'a pas abouti. Merci de renvoyer le formulaire."
      return render :new, status: :unprocessable_entity
    end

    if @quote.save
      begin
        QuoteMailer.new_quote_admin(@quote).deliver_now
        QuoteMailer.new_quote_confirmation(@quote).deliver_now

        redirect_with_success
      rescue StandardError => e
        Rails.logger.error("[QuotesController#create] Échec envoi email : #{e.class} - #{e.message}")

        flash.now[:mail_delivery_failed] = true
        render :new, status: :unprocessable_entity
      end
    else
      flash.now[:error] = "Il y a eu une erreur dans votre formulaire. Veuillez vérifier les champs marqués en rouge."
      render :new, status: :unprocessable_entity
    end
  end

  private

  def redirect_with_success
    flash[:success] = SUCCESS_MESSAGE
    redirect_to quote_path, notice: "Votre demande de devis a été envoyée avec succès !"
  end

  def quote_params
    params.require(:quote).permit(
      :prenom, :nom, :email, :telephone, :adresse, :service_souhaite, :commentaires, :rgpd_accepted
    )
  end
end
